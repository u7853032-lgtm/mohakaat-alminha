import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/native_bridge.dart';
import '../core/security.dart';
import '../core/theme.dart';
import '../models/app_models.dart';
import '../providers/app_providers.dart';
import '../services/ai_proxy_service.dart';
import '../services/sample_data.dart';
import '../widgets/common_widgets.dart';
import 'welcome_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _proxyCtrl = TextEditingController();
  final _backupPassCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _proxyCtrl.text = ref.read(aiSettingsProvider).proxyUrl;
  }

  @override
  void dispose() {
    _proxyCtrl.dispose();
    _backupPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _exportEncryptedBackup() async {
    final pass = _backupPassCtrl.text;
    if (pass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل كلمة مرور للنسخة الاحتياطية (6 أحرف على الأقل).')),
      );
      return;
    }
    final payload = jsonEncode({
      'exportedAt': DateTime.now().toIso8601String(),
      'draft': ref.read(draftProvider).toJson(),
    });
    final encrypted = await SecurityService.encryptBackup(payload, pass);
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/mohakaat_backup_${DateTime.now().millisecondsSinceEpoch}.mbak');
    await f.writeAsString(encrypted);
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path)], text: 'نسخة احتياطية مشفّرة — محاكي المنحة'));
  }

  Future<void> _importEncryptedBackup() async {
    final pass = _backupPassCtrl.text;
    if (pass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل كلمة مرور فك التشفير أولاً (6 أحرف+).')),
      );
      return;
    }
    final res = await FilePicker.platform.pickFiles();
    final path = res?.files.single.path;
    if (path == null) return;
    try {
      final raw = await File(path).readAsString();
      final decrypted = await SecurityService.decryptBackup(raw, pass);
      final map = jsonDecode(decrypted) as Map<String, dynamic>;
      final draft = ApplicationDraft.fromJson(Map<String, dynamic>.from(map['draft'] as Map));
      ref.read(draftProvider.notifier).replace(draft);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم استيراد النسخة الاحتياطية المشفّرة بنجاح ✓')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(backgroundColor: AppColors.statusMissing, content: Text('فشل فك التشفير: كلمة المرور خطأ أو الملف تالف.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final ai = ref.watch(aiSettingsProvider);
    final db = ref.watch(databaseProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? 'الإعدادات والخصوصية والنسخ الاحتياطي' : 'Settings, Privacy & Backup',
          subtitle: isAr
              ? 'التشفير المحلي، لغة الواجهة، إعداد AI Proxy الاختياري، وإدارة البيانات.'
              : 'Local encryption, locale, optional AI proxy, and data management.',
          icon: Icons.settings_outlined,
          isAr: isAr,
        ),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: Text(isAr ? 'الوضع الليلي' : 'Dark Mode'),
                value: isDark,
                onChanged: (v) => ref.read(themeModeProvider.notifier).state = v ? ThemeMode.dark : ThemeMode.light,
              ),
              SwitchListTile(
                title: Text(isAr ? 'اللغة العربية (RTL)' : 'Arabic Language (RTL)'),
                value: isAr,
                onChanged: (v) => ref.read(localeProvider.notifier).state = v ? const Locale('ar') : const Locale('en'),
              ),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: Text(isAr ? 'إرسال تنبيه محلي تجريبي' : 'Send Test Local Reminder'),
                subtitle: Text(isAr ? 'للتذكير بموعد التقديم المتوقع 10 يناير 2027' : 'Reminder for expected Jan 10 window'),
                onTap: () async {
                  await NativeBridge.showNotification(
                    id: 1001,
                    title: isAr ? 'تذكير محاكي المنحة' : 'Simulator Reminder',
                    body: isAr ? 'الموعد المتوقع لفتح التقديم: 10 يناير 2027 (راجع الموقع الرسمي).' : 'Expected opening: Jan 10, 2027.',
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.security),
                title: Text(isAr ? 'حالة تشفير قاعدة البيانات' : 'Database Encryption Status'),
                subtitle: Text(db.cipherActive ? 'SQLCipher نشط (${db.cipherVersion})' : 'SQLite محلي (${db.cipherVersion})'),
              ),
            ],
          ),
        ),
        // Optional AI Backend Proxy
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isAr ? 'AI السحابي الاختياري (Backend Proxy فقط)' : 'Optional Cloud AI Proxy', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                const SizedBox(height: 4),
                Text(
                  isAr
                      ? 'لا توجد أي مفاتيح API داخل ملف APK. بدون Proxy يعمل التطبيق بالتقييم المحلي بقواعد واضحة.'
                      : 'No API keys are bundled in the APK. Without a proxy, local rule evaluation is used.',
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _proxyCtrl,
                  decoration: InputDecoration(labelText: isAr ? 'رابط HTTPS Proxy (اختياري)' : 'HTTPS Proxy URL'),
                  onChanged: (v) => ref.read(aiSettingsProvider.notifier).state = AiProxySettings(
                    proxyUrl: v,
                    provider: ai.provider,
                    explicitConsent: ai.explicitConsent,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: ai.provider,
                  decoration: InputDecoration(labelText: isAr ? 'المزوّد عبر Proxy' : 'Provider'),
                  items: const [
                    DropdownMenuItem(value: 'gemini', child: Text('Gemini (أساسي)')),
                    DropdownMenuItem(value: 'openai', child: Text('OpenAI (اختياري)')),
                  ],
                  onChanged: (v) => ref.read(aiSettingsProvider.notifier).state = AiProxySettings(
                    proxyUrl: ai.proxyUrl,
                    provider: v ?? 'gemini',
                    explicitConsent: ai.explicitConsent,
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: ai.explicitConsent,
                  title: Text(
                    isAr
                        ? 'موافقة صريحة: أرسل نص خطاب النية والأنشطة فقط بعد حذف الأسماء (يشترط 18 سنة فأكثر).'
                        : 'Explicit consent: send sanitized letter/activities only (age 18+ required).',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onChanged: (v) => ref.read(aiSettingsProvider.notifier).state = AiProxySettings(
                    proxyUrl: ai.proxyUrl,
                    provider: ai.provider,
                    explicitConsent: v ?? false,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Encrypted Backup
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isAr ? 'نسخ احتياطي مشفّر (AES-256-GCM)' : 'Encrypted Backup (AES-256-GCM)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                const SizedBox(height: 8),
                TextField(
                  controller: _backupPassCtrl,
                  obscureText: true,
                  decoration: InputDecoration(labelText: isAr ? 'كلمة مرور النسخة (6+ أحرف)' : 'Backup passphrase'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _exportEncryptedBackup,
                        icon: const Icon(Icons.upload_outlined),
                        label: Text(isAr ? 'تصدير مشفّر' : 'Export'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _importEncryptedBackup,
                        icon: const Icon(Icons.download_outlined),
                        label: Text(isAr ? 'استيراد مشفّر' : 'Import'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // Demo fill & Wipe all data
        const SizedBox(height: 8),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary, minimumSize: const Size(double.infinity, 46)),
          icon: const Icon(Icons.auto_fix_high),
          label: Text(isAr ? 'املأ بيانات تجريبية وهمية' : 'Fill Sample Demo Data'),
          onPressed: () {
            ref.read(draftProvider.notifier).replace(SampleDataGenerator.buildSampleDraft());
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تم ملء البيانات التجريبية الوهمية.')),
            );
          },
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.statusMissing,
            side: const BorderSide(color: AppColors.statusMissing),
            minimumSize: const Size(double.infinity, 46),
          ),
          icon: const Icon(Icons.delete_forever),
          label: Text(isAr ? 'امسح كل بياناتي نهائياً' : 'Wipe All My Data'),
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(isAr ? 'تأكيد مسح كل البيانات' : 'Confirm Data Wipe'),
                content: Text(isAr ? 'سيتم حذف الحساب المحلي والمسودة والسجلات نهائياً من الجهاز.' : 'All local data will be permanently erased.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(isAr ? 'إلغاء' : 'Cancel')),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusMissing),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(isAr ? 'امسح الآن' : 'Wipe Now'),
                  ),
                ],
              ),
            );
            if (ok == true) {
              await ref.read(databaseProvider).wipeAllUserData();
              ref.read(draftProvider.notifier).resetEmpty();
              ref.read(simulationReportProvider.notifier).state = null;
              ref.read(authProvider.notifier).resetAll();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                  (_) => false,
                );
              }
            }
          },
        ),
      ],
    );
  }
}
