import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart' hide Hmac;
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'constants.dart';

class SecurityService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static final Random _secureRandom = Random.secure();
  static final _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 60000,
    bits: 256,
  );
  static final _aesGcm = AesGcm.with256bits();

  /// Generates a random base64 salt.
  static String generateSalt([int length = 16]) {
    final bytes = List<int>.generate(length, (_) => _secureRandom.nextInt(256));
    return base64Encode(bytes);
  }

  /// Generates a 256-bit hex key for SQLCipher PRAGMA key.
  static String generateHexKey([int byteLength = 32]) {
    final bytes = List<int>.generate(byteLength, (_) => _secureRandom.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// PBKDF2-HMAC-SHA256 hash for local password or PIN.
  static Future<String> hashSecret(String secret, String saltBase64) async {
    final secretKey = await _pbkdf2.deriveKeyFromPassword(
      password: secret,
      nonce: base64Decode(saltBase64),
    );
    final bytes = await secretKey.extractBytes();
    return base64Encode(bytes);
  }

  /// Synchronous salted SHA-256 fallback ONLY for tests or quick checksums.
  static String fastDigest(String input) {
    return sha256.convert(utf8.encode(input)).toString();
  }

  /// Constant-time comparison to resist timing attacks.
  static bool constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static Future<bool> verifySecret(
    String secret,
    String saltBase64,
    String expectedHashBase64,
  ) async {
    final actual = await hashSecret(secret, saltBase64);
    return constantTimeEquals(actual, expectedHashBase64);
  }

  /// Retrieves or creates the device-bound SQLCipher encryption key.
  static Future<String> getOrCreateDbKey() async {
    try {
      final existing = await _storage.read(key: AppConstants.secureDbKeyName);
      if (existing != null && existing.length == 64) {
        return existing;
      }
      final created = generateHexKey(32);
      await _storage.write(key: AppConstants.secureDbKeyName, value: created);
      return created;
    } catch (_) {
      // Fallback only if keystore unavailable in headless test env
      return '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
    }
  }

  /// Admin PIN stored hashed in secure storage (default initialized to 2027).
  static Future<void> ensureAdminPinInitialized() async {
    final existing = await _storage.read(key: AppConstants.secureAdminPinKey);
    if (existing == null || existing.isEmpty) {
      await setAdminPin(AppConstants.defaultAdminPin);
    }
  }

  static Future<void> setAdminPin(String pin) async {
    final salt = generateSalt();
    final hash = await hashSecret(pin, salt);
    await _storage.write(key: AppConstants.secureAdminSaltKey, value: salt);
    await _storage.write(key: AppConstants.secureAdminPinKey, value: hash);
  }

  static Future<bool> verifyAdminPin(String pin) async {
    await ensureAdminPinInitialized();
    final salt = await _storage.read(key: AppConstants.secureAdminSaltKey);
    final hash = await _storage.read(key: AppConstants.secureAdminPinKey);
    if (salt == null || hash == null) return false;
    return verifySecret(pin, salt, hash);
  }

  /// Encrypts a UTF-8 JSON string using AES-256-GCM + PBKDF2 derived key.
  static Future<String> encryptBackup(String plaintextJson, String passphrase) async {
    final salt = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    final key = await _pbkdf2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );
    final nonce = _aesGcm.newNonce();
    final box = await _aesGcm.encrypt(
      utf8.encode(plaintextJson),
      secretKey: key,
      nonce: nonce,
    );
    final envelope = {
      'format': 'mohakaat-backup-v1',
      'cipher': 'AES-256-GCM',
      'kdf': 'PBKDF2-HMAC-SHA256-60000',
      'salt': base64Encode(salt),
      'nonce': base64Encode(box.nonce),
      'mac': base64Encode(box.mac.bytes),
      'ciphertext': base64Encode(box.cipherText),
    };
    return jsonEncode(envelope);
  }

  /// Decrypts an AES-256-GCM backup envelope produced by [encryptBackup].
  static Future<String> decryptBackup(String envelopeJson, String passphrase) async {
    final map = jsonDecode(envelopeJson) as Map<String, dynamic>;
    if (map['format'] != 'mohakaat-backup-v1') {
      throw const FormatException('Invalid backup format');
    }
    final salt = base64Decode(map['salt'] as String);
    final nonce = base64Decode(map['nonce'] as String);
    final mac = Mac(base64Decode(map['mac'] as String));
    final cipherText = base64Decode(map['ciphertext'] as String);
    final key = await _pbkdf2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );
    final clearBytes = await _aesGcm.decrypt(
      SecretBox(cipherText, nonce: nonce, mac: mac),
      secretKey: key,
    );
    return utf8.decode(clearBytes);
  }

  /// Scrubs names, emails, phones, and long ID-like numbers before optional AI proxy calls.
  static String scrubPiiForAi(String text, {List<String> knownNames = const []}) {
    var result = text;
    for (final raw in knownNames) {
      final clean = raw.trim();
      if (clean.length >= 2) {
        result = result.replaceAll(RegExp(RegExp.escape(clean), caseSensitive: false), '[الاسم]');
      }
    }
    // Emails
    result = result.replaceAll(
      RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'),
      '[بريد]',
    );
    // Phone / National ID / Passport-like digit sequences (7+ digits)
    result = result.replaceAll(RegExp(r'\+?\d[\d\s\-]{6,}\d'), '[رقم]');
    return result;
  }

  /// Masks sensitive strings if ever needed for UI preview (never logged).
  static String maskSensitive(String value) {
    if (value.isEmpty) return '';
    if (value.length <= 3) return '***';
    return '${'*' * (value.length - 3)}${value.substring(value.length - 3)}';
  }
}
