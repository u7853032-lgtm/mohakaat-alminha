import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';
import 'auth_screen.dart';
import 'eligibility_screen.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final isAr = locale.languageCode == 'ar';
    final cfgAsync = ref.watch(configProvider);
    final cs = Theme.of(context).colorScheme;

    final openDate = cfgAsync.valueOrNull?.dates.applicationOpen ?? DateTime(2027, 1, 10);
    final stipend = cfgAsync.valueOrNull?.eligibility.stipendUndergraduateTl ?? 6500;
    final daysLeft = openDate.difference(DateTime.now()).inDays;

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'محاكي المنحة التركية' : 'Scholarship Simulator'),
        actions: [
          IconButton(
            tooltip: isAr ? 'English' : 'العربية',
            onPressed: () {
              ref.read(localeProvider.notifier).state =
                  isAr ? const Locale('en') : const Locale('ar');
            },
            icon: const Icon(Icons.language),
          ),
          IconButton(
            tooltip: isAr ? 'تبديل الوضع' : 'Toggle Theme',
            onPressed: () {
              final cur = ref.read(themeModeProvider);
              ref.read(themeModeProvider.notifier).state =
                  cur == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
            },
            icon: const Icon(Icons.brightness_6_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          DisclaimerBanner(isArabic: isAr),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                // Hero card (independent academic styling, no official logo/flag)
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, Color(0xFF1A6576)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isAr ? 'محاكي تدريبي • بكالوريوس 2027' : 'Practice Simulator • UG 2027',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        isAr
                            ? 'تدرّب على رحلة التقديم كاملة\nمن الأهلية حتى النتيجة النهائية'
                            : 'Practice the full application journey\nfrom eligibility to final simulation',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        isAr
                            ? 'يعمل بدون إنترنت وبقاعدة بيانات مشفّرة محلياً. يشمل 21 قسماً، فحص مستندات Tesseract (عربي/إنجليزي)، بنك 440 سؤالاً، مقابلة شخصية، ومحاكاة مونت كارلو (1000 جولة).'
                            : 'Offline-first with encrypted local storage. Includes 21 sections, on-device Tesseract OCR (ara+eng), 440-question bank, interview simulator, and 1,000-run Monte Carlo.',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13.5, height: 1.45),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // Countdown Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: AppColors.secondary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                daysLeft > 0 ? '$daysLeft' : '0',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.secondary,
                                ),
                              ),
                              Text(
                                isAr ? 'يوم' : 'days',
                                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAr ? 'العد التنازلي للموعد المتوقع' : 'Countdown to expected opening',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isAr
                                    ? 'متوقع: 10 يناير – 20 فبراير 2027 (غير رسمي حتى الإعلان).'
                                    : 'Expected: Jan 10 – Feb 20, 2027 (unofficial until announced).',
                                style: TextStyle(fontSize: 12.5, color: Theme.of(context).textTheme.bodySmall?.color),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Benefits Grid
                Text(
                  isAr ? 'مزايا المنحة المرجعية (للمعرفة التدريبية)' : 'Reference Scholarship Benefits',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _BenefitChip(icon: Icons.payments_outlined, label: isAr ? 'راتب مرجعي $stipend ليرة/شهر' : '$stipend TL/mo ref. stipend'),
                    _BenefitChip(icon: Icons.school_outlined, label: isAr ? 'إعفاء من الرسوم الجامعية' : 'Tuition waiver'),
                    _BenefitChip(icon: Icons.home_work_outlined, label: isAr ? 'سكن طلابي وتأمين صحي' : 'Housing & health insurance'),
                    _BenefitChip(icon: Icons.translate, label: isAr ? 'سنة لغة تركية مجانية' : 'Free Turkish prep year'),
                    _BenefitChip(icon: Icons.flight_takeoff, label: isAr ? 'تذكرة سفر ذهاب وعودة' : 'Round-trip flight'),
                    _BenefitChip(icon: Icons.lock_outline, label: isAr ? 'خصوصية كاملة محلياً' : '100% local privacy'),
                  ],
                ),
                const SizedBox(height: 20),
                // Actions
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const EligibilityScreen()),
                    );
                  },
                  icon: const Icon(Icons.fact_check_outlined),
                  label: Text(isAr ? 'هل أنا مؤهل؟ (فحص سريع)' : 'Am I eligible? (Quick check)'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    backgroundColor: AppColors.secondary,
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AuthScreen()),
                    );
                  },
                  icon: const Icon(Icons.person_outline),
                  label: Text(isAr ? 'الدخول أو إنشاء حساب محلي' : 'Sign in or create local account'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    backgroundColor: cs.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isAr
                      ? 'لا يستخدم التطبيق أي تسجيل دخول عبر Google أو Firebase. كل البيانات تُحفظ محلياً ومشفّرة على جهازك فقط.'
                      : 'No Google Sign-In or Firebase Auth. All data stays encrypted locally on your device.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: Theme.of(context).textTheme.bodySmall?.color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _BenefitChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cs.primary.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: cs.primary),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
