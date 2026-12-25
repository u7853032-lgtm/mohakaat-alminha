import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants.dart';
import '../core/security.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  bool _unlocked = false;
  final _pinCtrl = TextEditingController();
  final _jsonCtrl = TextEditingController();
  String _selectedKey = 'eligibility';
  String _statusMsg = '';

  static const _keys = {
    'eligibility': ('شروط الأهلية والحدود', 'config/eligibility_rules.json'),
    'dates': ('المواعيد والخط الزمني', 'config/scholarship_dates.json'),
    'weights': ('أوزان التقييم', 'config/scoring_weights.json'),
    'programs': ('الجامعات والبرامج والمقاعد', 'config/universities_programs.json'),
    'simulation': ('توزيع المتقدمين الوهميين', 'config/simulation_config.json'),
    'questions': ('بنك الأسئلة', 'config/questions_bank.json'),
  };

  @override
  void dispose() {
    _pinCtrl.dispose();
    _jsonCtrl.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    final ok = await SecurityService.verifyAdminPin(_pinCtrl.text.trim());
    if (!ok) {
      setState(() => _statusMsg = 'رمز PIN غير صحيح. (الافتراضي الأولي للتدريب: ${AppConstants.defaultAdminPin})');
      return;
    }
    setState(() {
      _unlocked = true;
      _statusMsg = '';
    });
    await _loadConfig(_selectedKey);
  }

  Future<void> _loadConfig(String key) async {
    final db = ref.read(databaseProvider);
    final override = await db.getConfigOverride(key);
    if (override != null && override.isNotEmpty) {
      _jsonCtrl.text = override;
    } else {
      _jsonCtrl.text = await rootBundle.loadString(_keys[key]!.$2);
    }
    setState(() {
      _selectedKey = key;
      _statusMsg = override != null ? 'تم تحميل نسخة الإدارة المخصّصة.' : 'تم تحميل ملف JSON الافتراضي.';
    });
  }

  Future<void> _saveOverride() async {
    try {
      final decoded = jsonDecode(_jsonCtrl.text);
      if (decoded is! Map) throw const FormatException('Root must be JSON object');
      await ref.read(databaseProvider).saveConfigOverride(_selectedKey, const JsonEncoder.withIndent('  ').convert(decoded));
      ref.read(configVersionTickProvider.notifier).state++;
      setState(() => _statusMsg = 'تم حفظ التعديلات وتحديث التطبيق بنجاح ✓');
    } catch (e) {
      setState(() => _statusMsg = 'خطأ في صيغة JSON: $e');
    }
  }

  Future<void> _resetDefault() async {
    await ref.read(databaseProvider).clearConfigOverride(_selectedKey);
    ref.read(configVersionTickProvider.notifier).state++;
    await _loadConfig(_selectedKey);
    setState(() => _statusMsg = 'تمت الاستعادة إلى الملف الافتراضي ✓');
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';

    if (!_unlocked) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SectionHeaderCard(
            title: isAr ? 'لوحة الإدارة (محمية برمز PIN)' : 'Admin Panel (PIN Protected)',
            subtitle: isAr
                ? 'لتعديل الشروط والبرامج والمقاعد والأوزان وتوزيع المتقدمين الوهميين.'
                : 'Edit rules, dates, weights, programs, seats, and synthetic distribution.',
            icon: Icons.admin_panel_settings_outlined,
            isAr: isAr,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _pinCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isAr ? 'أدخل رمز PIN للإدارة' : 'Enter Admin PIN',
                      helperText: isAr ? 'الرمز الافتراضي الأولي: ${AppConstants.defaultAdminPin}' : 'Default initial PIN: ${AppConstants.defaultAdminPin}',
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _unlock,
                    icon: const Icon(Icons.lock_open),
                    label: Text(isAr ? 'فتح لوحة الإدارة' : 'Unlock Admin'),
                    style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 46)),
                  ),
                  if (_statusMsg.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(_statusMsg, style: const TextStyle(color: AppColors.statusMissing, fontWeight: FontWeight.bold)),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? 'إدارة الإعدادات (JSON Overrides)' : 'Admin Config Overrides',
          subtitle: isAr ? 'كل التعديلات تُحفظ محلياً في قاعدة البيانات المشفّرة وتطبّق فوراً.' : 'Saved locally inside encrypted DB.',
          icon: Icons.tune,
          isAr: isAr,
        ),
        DropdownButtonFormField<String>(
          value: _selectedKey,
          decoration: InputDecoration(labelText: isAr ? 'ملف الإعدادات' : 'Config File'),
          items: _keys.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value.$1))).toList(),
          onChanged: (v) {
            if (v != null) _loadConfig(v);
          },
        ),
        const SizedBox(height: 10),
        if (_statusMsg.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(_statusMsg, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
          ),
        TextField(
          controller: _jsonCtrl,
          maxLines: 14,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _saveOverride,
                icon: const Icon(Icons.save),
                label: Text(isAr ? 'حفظ وتطبيق' : 'Save & Apply'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _resetDefault,
              icon: const Icon(Icons.restore),
              label: Text(isAr ? 'استعادة الافتراضي' : 'Reset'),
            ),
          ],
        ),
      ],
    );
  }
}
