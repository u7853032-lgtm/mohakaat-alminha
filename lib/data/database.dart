import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../core/security.dart';

part 'database.g.dart';

class LocalAccounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get username => text().unique()();
  TextColumn get email => text()();
  TextColumn get passwordHash => text()();
  TextColumn get passwordSalt => text()();
  TextColumn get pinHash => text().withDefault(const Constant(''))();
  TextColumn get pinSalt => text().withDefault(const Constant(''))();
  TextColumn get securityQuestion => text()();
  TextColumn get securityAnswerHash => text()();
  TextColumn get securityAnswerSalt => text()();
  BoolColumn get consentAccepted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class DraftEntries extends Table {
  TextColumn get key => text()(); // e.g. 'active_draft' or 'user_<id>'
  TextColumn get payloadJson => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {key};
}

class ConfigOverrides extends Table {
  TextColumn get configKey => text()(); // eligibility | dates | weights | programs | simulation | questions
  TextColumn get payloadJson => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {configKey};
}

class ExamHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get mode => text()(); // full_exam | rules | turkey | english | major | profile
  RealColumn get scorePercent => real()();
  IntColumn get totalQuestions => integer()();
  IntColumn get correctCount => integer()();
  IntColumn get durationSeconds => integer()();
  TextColumn get weakAreasJson => text()();
  DateTimeColumn get takenAt => dateTime().withDefault(currentDateAndTime)();
}

class AppPreferences extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

class AuditEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get eventType => text()(); // NEVER contains PII or sensitive fields
  TextColumn get summary => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(tables: [
  LocalAccounts,
  DraftEntries,
  ConfigOverrides,
  ExamHistory,
  AppPreferences,
  AuditEvents,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openEncryptedConnection());

  bool cipherActive = false;
  String cipherVersion = 'unknown';

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openEncryptedConnection() {
    return LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      final dbFile = File(p.join(dir.path, 'mohakaat_secure.sqlite'));
      final hexKey = await SecurityService.getOrCreateDbKey();
      return NativeDatabase.createInBackground(
        dbFile,
        setup: (rawDb) {
          try {
            rawDb.execute("PRAGMA key = \"x'$hexKey'\";");
          } catch (_) {
            // If cipher pragma is unsupported on plain host SQLite during tests
          }
          rawDb.execute('PRAGMA foreign_keys = ON;');
        },
      );
    });
  }

  /// Checks whether SQLCipher encryption is active on the current connection.
  Future<void> probeCipherStatus() async {
    try {
      final rows = await customSelect('PRAGMA cipher_version;').get();
      if (rows.isNotEmpty) {
        final v = rows.first.data.values.first?.toString() ?? '';
        cipherActive = v.isNotEmpty;
        cipherVersion = v.isNotEmpty ? v : 'plain';
      } else {
        cipherActive = false;
        cipherVersion = 'plain';
      }
    } catch (_) {
      cipherActive = false;
      cipherVersion = 'unavailable';
    }
  }

  // --- Accounts ---
  Future<LocalAccount?> getFirstAccount() async {
    final list = await select(localAccounts).get();
    return list.isEmpty ? null : list.first;
  }

  Future<LocalAccount?> findAccountByUsername(String username) async {
    final normalized = username.trim().toLowerCase();
    return (select(localAccounts)..where((t) => t.username.equals(normalized))).getSingleOrNull();
  }

  Future<int> insertAccount(LocalAccountsCompanion account) => into(localAccounts).insert(account);

  // --- Drafts ---
  Future<void> saveDraftJson(String key, String jsonStr) async {
    await into(draftEntries).insertOnConflictUpdate(
      DraftEntriesCompanion.insert(
        key: key,
        payloadJson: jsonStr,
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<String?> loadDraftJson(String key) async {
    final row = await (select(draftEntries)..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.payloadJson;
  }

  // --- Config Overrides (Admin) ---
  Future<void> saveConfigOverride(String configKey, String jsonStr) async {
    await into(configOverrides).insertOnConflictUpdate(
      ConfigOverridesCompanion.insert(
        configKey: configKey,
        payloadJson: jsonStr,
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<String?> getConfigOverride(String configKey) async {
    final row = await (select(configOverrides)..where((t) => t.configKey.equals(configKey))).getSingleOrNull();
    return row?.payloadJson;
  }

  Future<void> clearConfigOverride(String configKey) async {
    await (delete(configOverrides)..where((t) => t.configKey.equals(configKey))).go();
  }

  Future<Map<String, String>> getAllConfigOverrides() async {
    final rows = await select(configOverrides).get();
    return {for (final r in rows) r.configKey: r.payloadJson};
  }

  // --- Exam History ---
  Future<int> saveExamResult(ExamHistoryCompanion entry) => into(examHistory).insert(entry);

  Future<List<ExamHistoryData>> getRecentExams({int limit = 20}) {
    return (select(examHistory)
          ..orderBy([(t) => OrderingTerm.desc(t.takenAt)])
          ..limit(limit))
        .get();
  }

  // --- Preferences ---
  Future<void> setPref(String key, String value) async {
    await into(appPreferences).insertOnConflictUpdate(
      AppPreferencesCompanion.insert(key: key, value: value),
    );
  }

  Future<String?> getPref(String key) async {
    final row = await (select(appPreferences)..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  // --- Non-PII Audit Log ---
  Future<void> logEvent(String type, String safeSummary) async {
    // Strictly never log sensitive fields
    await into(auditEvents).insert(
      AuditEventsCompanion.insert(eventType: type, summary: safeSummary),
    );
  }

  Future<List<AuditEvent>> getRecentAuditEvents({int limit = 50}) {
    return (select(auditEvents)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(limit))
        .get();
  }

  /// Complete wipe ("امسح كل بياناتي").
  Future<void> wipeAllUserData() async {
    await transaction(() async {
      await delete(localAccounts).go();
      await delete(draftEntries).go();
      await delete(examHistory).go();
      await delete(auditEvents).go();
      await delete(appPreferences).go();
    });
  }
}
