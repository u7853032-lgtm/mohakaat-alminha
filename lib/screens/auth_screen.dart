import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/security.dart';
import '../data/database.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';
import 'home_shell.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _isRegister = true;
  bool _busy = false;
  String _error = '';

  // Register fields (Section 3 exact spec)
  final _firstCtrl = TextEditingController();
  final _middleCtrl = TextEditingController();
  final _lastCtrl = TextEditingController();
  String _gender = 'male';
  DateTime _dob = DateTime(2008, 5, 14);
  String _nationality = 'EG';
  final _emailCtrl = TextEditingController();
  final _emailConfirmCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _passwordConfirmCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  String _secQuestion = 'ما اسم أول مدرسة التحقت بها؟';
  final _secAnswerCtrl = TextEditingController();
  bool _consent = false;

  // Login fields
  final _loginUserCtrl = TextEditingController();
  final _loginSecretCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final hasAcc = ref.read(authProvider).hasAccount;
    _isRegister = !hasAcc;
    final accUser = ref.read(authProvider).username;
    if (accUser.isNotEmpty) _loginUserCtrl.text = accUser;
  }

  @override
  void dispose() {
    for (final c in [
      _firstCtrl,
      _middleCtrl,
      _lastCtrl,
      _emailCtrl,
      _emailConfirmCtrl,
      _passwordCtrl,
      _passwordConfirmCtrl,
      _pinCtrl,
      _secAnswerCtrl,
      _loginUserCtrl,
      _loginSecretCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submitRegister() async {
    setState(() {
      _error = '';
      _busy = true;
    });
    try {
      final first = _firstCtrl.text.trim();
      final last = _lastCtrl.text.trim();
      final email = _emailCtrl.text.trim().toLowerCase();
      final email2 = _emailConfirmCtrl.text.trim().toLowerCase();
      final pass = _passwordCtrl.text;
      final pass2 = _passwordConfirmCtrl.text;
      final pin = _pinCtrl.text.trim();
      final ans = _secAnswerCtrl.text.trim().toLowerCase();

      if (first.isEmpty || last.isEmpty) {
        throw Exception('يرجى إدخال الاسم الأول واللقب.');
      }
      if (!email.contains('@') || email != email2) {
        throw Exception('البريد الإلكتروني غير صحيح أو غير متطابق.');
      }
      if (pass.length < 6 || pass != pass2) {
        throw Exception('كلمة المرور يجب أن تكون 6 أحرف على الأقل ومتطابقة.');
      }
      if (pin.isNotEmpty && pin.length < 4) {
        throw Exception('رمز PIN الاختياري يجب أن يكون 4 أرقام على الأقل.');
      }
      if (ans.length < 2) {
        throw Exception('يرجى إدخال إجابة سؤال الأمان.');
      }
      if (!_consent) {
        throw Exception('يجب الموافقة على شروط المحاكاة المحلية.');
      }

      final db = ref.read(databaseProvider);
      final pSalt = SecurityService.generateSalt();
      final pHash = await SecurityService.hashSecret(pass, pSalt);
      final aSalt = SecurityService.generateSalt();
      final aHash = await SecurityService.hashSecret(ans, aSalt);
      String pinSalt = '';
      String pinHash = '';
      if (pin.isNotEmpty) {
        pinSalt = SecurityService.generateSalt();
        pinHash = await SecurityService.hashSecret(pin, pinSalt);
      }

      final username = email.split('@').first.toLowerCase();
      await db.insertAccount(LocalAccountsCompanion.insert(
        username: username,
        email: email,
        passwordHash: pHash,
        passwordSalt: pSalt,
        pinHash: Value(pinHash),
        pinSalt: Value(pinSalt),
        securityQuestion: _secQuestion,
        securityAnswerHash: aHash,
        securityAnswerSalt: aSalt,
        consentAccepted: const Value(true),
      ));
      await db.logEvent('auth_register', 'Local account created (no PII logged)');

      // Pre-fill Section 5 Personal basics
      ref.read(draftProvider.notifier).update((d) {
        d.firstName = first;
        d.middleName = _middleCtrl.text.trim();
        d.lastName = last;
        d.gender = _gender;
        d.birthDate = _dob.toIso8601String().split('T').first;
        d.nationalityCode = _nationality;
      }, immediate: true);

      ref.read(authProvider.notifier).loginSuccess(username);
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeShell()),
          (_) => false,
        );
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitLogin() async {
    setState(() {
      _error = '';
      _busy = true;
    });
    try {
      final db = ref.read(databaseProvider);
      final acc = await db.getFirstAccount();
      if (acc == null) {
        throw Exception('لا يوجد حساب محلي مسجّل بعد. أنشئ حساباً أولاً.');
      }
      final secret = _loginSecretCtrl.text;
      final okPass = await SecurityService.verifySecret(secret, acc.passwordSalt, acc.passwordHash);
      final okPin = acc.pinHash.isNotEmpty &&
          await SecurityService.verifySecret(secret.trim(), acc.pinSalt, acc.pinHash);
      if (!okPass && !okPin) {
        throw Exception('كلمة المرور أو رمز PIN غير صحيح.');
      }
      await db.logEvent('auth_login', 'Local login succeeded');
      ref.read(authProvider.notifier).loginSuccess(acc.username);
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeShell()),
          (_) => false,
        );
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPasswordDialog() async {
    final db = ref.read(databaseProvider);
    final acc = await db.getFirstAccount();
    if (acc == null || !mounted) return;
    final ansCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استعادة الحساب بسؤال الأمان'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(acc.securityQuestion, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(controller: ansCtrl, decoration: const InputDecoration(labelText: 'الإجابة')),
            const SizedBox(height: 8),
            TextField(
              controller: newPassCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'كلمة المرور الجديدة (6+ أحرف)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final ok = await SecurityService.verifySecret(
                ansCtrl.text.trim().toLowerCase(),
                acc.securityAnswerSalt,
                acc.securityAnswerHash,
              );
              if (!ok || newPassCtrl.text.length < 6) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('الإجابة غير صحيحة أو كلمة المرور قصيرة.')),
                  );
                }
                return;
              }
              final newSalt = SecurityService.generateSalt();
              final newHash = await SecurityService.hashSecret(newPassCtrl.text, newSalt);
              await (db.update(db.localAccounts)..where((t) => t.id.equals(acc.id))).write(
                LocalAccountsCompanion(passwordHash: Value(newHash), passwordSalt: Value(newSalt)),
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم تحديث كلمة المرور المحلية بنجاح.')),
                );
              }
            },
            child: const Text('تحديث'),
          ),
        ],
      ),
    );
    ansCtrl.dispose();
    newPassCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final auth = ref.watch(authProvider);
    final cfg = ref.watch(configProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'الحساب المحلي الآمن' : 'Local Secure Account')),
      body: Column(
        children: [
          DisclaimerBanner(isArabic: isAr),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SectionHeaderCard(
                  title: isAr ? 'حساب محلي فقط (مشفّر)' : 'Local Account Only',
                  subtitle: isAr
                      ? 'كلمة المرور/PIN مخزنة كـ PBKDF2-SHA256 hash. بدون Google أو Firebase.'
                      : 'Password/PIN stored as PBKDF2-SHA256 hash. No Google or Firebase.',
                  icon: Icons.lock_person_outlined,
                  isAr: isAr,
                ),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: false, label: Text(isAr ? 'تسجيل الدخول' : 'Sign In'), icon: const Icon(Icons.login)),
                    ButtonSegment(value: true, label: Text(isAr ? 'إنشاء حساب' : 'Register'), icon: const Icon(Icons.person_add)),
                  ],
                  selected: {_isRegister},
                  onSelectionChanged: (s) => setState(() {
                    _isRegister = s.first;
                    _error = '';
                  }),
                ),
                const SizedBox(height: 12),
                if (_error.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                    ),
                    child: Text(_error, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                  ),
                if (!_isRegister)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          TextField(
                            controller: _loginUserCtrl,
                            decoration: InputDecoration(
                              labelText: isAr ? 'اسم المستخدم (محلي)' : 'Username',
                              prefixIcon: const Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _loginSecretCtrl,
                            obscureText: true,
                            decoration: InputDecoration(
                              labelText: isAr ? 'كلمة المرور أو رمز PIN' : 'Password or PIN',
                              prefixIcon: const Icon(Icons.password),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: _busy ? null : _submitLogin,
                            icon: _busy
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.login),
                            label: Text(isAr ? 'دخول' : 'Sign In'),
                            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                          ),
                          if (auth.hasAccount)
                            TextButton(
                              onPressed: _forgotPasswordDialog,
                              child: Text(isAr ? 'نسيت كلمة المرور؟ (سؤال الأمان)' : 'Forgot password? (Security Q)'),
                            ),
                        ],
                      ),
                    ),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          TextField(controller: _firstCtrl, decoration: InputDecoration(labelText: isAr ? 'الاسم الأول *' : 'First Name *')),
                          const SizedBox(height: 10),
                          TextField(controller: _middleCtrl, decoration: InputDecoration(labelText: isAr ? 'الاسم الأوسط' : 'Middle Name')),
                          const SizedBox(height: 10),
                          TextField(controller: _lastCtrl, decoration: InputDecoration(labelText: isAr ? 'اللقب (العائلة) *' : 'Last Name *')),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            value: _gender,
                            decoration: InputDecoration(labelText: isAr ? 'النوع' : 'Gender'),
                            items: [
                              DropdownMenuItem(value: 'male', child: Text(isAr ? 'ذكر' : 'Male')),
                              DropdownMenuItem(value: 'female', child: Text(isAr ? 'أنثى' : 'Female')),
                            ],
                            onChanged: (v) => setState(() => _gender = v ?? 'male'),
                          ),
                          const SizedBox(height: 10),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.cake_outlined),
                            title: Text(isAr ? 'تاريخ الميلاد *' : 'Birth Date *'),
                            subtitle: Text(_dob.toIso8601String().split('T').first),
                            trailing: OutlinedButton(
                              onPressed: () async {
                                final d = await showDatePicker(
                                  context: context,
                                  initialDate: _dob,
                                  firstDate: DateTime(1995),
                                  lastDate: DateTime(2015),
                                );
                                if (d != null) setState(() => _dob = d);
                              },
                              child: Text(isAr ? 'اختيار' : 'Pick'),
                            ),
                          ),
                          if (cfg != null) ...[
                            DropdownButtonFormField<String>(
                              value: _nationality,
                              decoration: InputDecoration(labelText: isAr ? 'الجنسية *' : 'Nationality *'),
                              items: cfg.countries
                                  .map((c) => DropdownMenuItem(value: c.code, child: Text(isAr ? c.nameAr : c.nameEn)))
                                  .toList(),
                              onChanged: (v) => setState(() => _nationality = v ?? 'EG'),
                            ),
                            const SizedBox(height: 10),
                          ],
                          TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: isAr ? 'البريد الإلكتروني (محلي) *' : 'Email (local) *')),
                          const SizedBox(height: 10),
                          TextField(controller: _emailConfirmCtrl, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: isAr ? 'تأكيد البريد الإلكتروني *' : 'Confirm Email *')),
                          const SizedBox(height: 10),
                          TextField(controller: _passwordCtrl, obscureText: true, decoration: InputDecoration(labelText: isAr ? 'كلمة المرور (6+ أحرف) *' : 'Password (6+ chars) *')),
                          const SizedBox(height: 10),
                          TextField(controller: _passwordConfirmCtrl, obscureText: true, decoration: InputDecoration(labelText: isAr ? 'تأكيد كلمة المرور *' : 'Confirm Password *')),
                          const SizedBox(height: 10),
                          TextField(controller: _pinCtrl, obscureText: true, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: isAr ? 'رمز PIN سريع (اختياري، 4+ أرقام)' : 'Optional quick PIN (4+ digits)')),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            value: _secQuestion,
                            decoration: InputDecoration(labelText: isAr ? 'سؤال الأمان *' : 'Security Question *'),
                            items: const [
                              DropdownMenuItem(value: 'ما اسم أول مدرسة التحقت بها؟', child: Text('ما اسم أول مدرسة التحقت بها؟')),
                              DropdownMenuItem(value: 'ما المدينة التي وُلدت فيها؟', child: Text('ما المدينة التي وُلدت فيها؟')),
                              DropdownMenuItem(value: 'ما اسم معلمك المفضل؟', child: Text('ما اسم معلمك المفضل؟')),
                            ],
                            onChanged: (v) => setState(() => _secQuestion = v ?? _secQuestion),
                          ),
                          const SizedBox(height: 10),
                          TextField(controller: _secAnswerCtrl, decoration: InputDecoration(labelText: isAr ? 'إجابة سؤال الأمان *' : 'Security Answer *')),
                          const SizedBox(height: 10),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _consent,
                            onChanged: (v) => setState(() => _consent = v ?? false),
                            title: Text(
                              isAr
                                  ? 'أوافق على أن هذا التطبيق محاكاة تدريبية غير رسمية ولا يُرسل أي بيانات.'
                                  : 'I agree this is an unofficial practice simulator and submits no real data.',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            onPressed: _busy ? null : _submitRegister,
                            icon: _busy
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.check),
                            label: Text(isAr ? 'إنشاء الحساب المحلي والبدء' : 'Create Local Account & Start'),
                            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
