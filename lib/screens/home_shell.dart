import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../services/sample_data.dart';
import '../widgets/common_widgets.dart';
import 'admin_screen.dart';
import 'documents_screen.dart';
import 'exams_screen.dart';
import 'interview_location_joint_screen.dart';
import 'interview_sim_screen.dart';
import 'letter_screen.dart';
import 'preferences_screen.dart';
import 'recommendations_screen.dart';
import 'results_screen.dart';
import 'review_submit_screen.dart';
import 'sections_personal_edu.dart';
import 'sections_profile_extra.dart';
import 'settings_screen.dart';

class _NavItem {
  final String id;
  final String titleAr;
  final String titleEn;
  final IconData icon;
  final Widget Function() builder;
  final bool hasStatus;

  const _NavItem({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.icon,
    required this.builder,
    this.hasStatus = true,
  });
}

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  String _selectedId = 'dashboard';

  late final List<_NavItem> _items = [
    _NavItem(id: 'dashboard', titleAr: 'لوحة التحكم', titleEn: 'Dashboard', icon: Icons.dashboard_outlined, builder: () => _DashboardView(onSelect: _select), hasStatus: false),
    _NavItem(id: AppConstants.secPersonal, titleAr: '5. البيانات الشخصية', titleEn: '5. Personal', icon: Icons.person_outline, builder: () => const PersonalSectionScreen()),
    _NavItem(id: AppConstants.secFamily, titleAr: '6. العائلة', titleEn: '6. Family', icon: Icons.family_restroom_outlined, builder: () => const FamilySectionScreen()),
    _NavItem(id: AppConstants.secContact, titleAr: '7. بيانات الاتصال', titleEn: '7. Contact', icon: Icons.contact_phone_outlined, builder: () => const ContactSectionScreen()),
    _NavItem(id: AppConstants.secEducation, titleAr: '8. التعليم', titleEn: '8. Education', icon: Icons.school_outlined, builder: () => const EducationSectionScreen()),
    _NavItem(id: AppConstants.secLanguages, titleAr: '9. اللغات', titleEn: '9. Languages', icon: Icons.translate, builder: () => const LanguagesSectionScreen()),
    _NavItem(id: AppConstants.secExperience, titleAr: '10. الخبرة العملية', titleEn: '10. Experience', icon: Icons.work_outline, builder: () => const ExperienceSectionScreen()),
    _NavItem(id: AppConstants.secTests, titleAr: '11. الاختبارات الدولية', titleEn: '11. Intl Tests', icon: Icons.workspace_premium_outlined, builder: () => const InternationalTestsSectionScreen()),
    _NavItem(id: AppConstants.secActivities, titleAr: '12. الأنشطة والإنجازات', titleEn: '12. Activities', icon: Icons.emoji_events_outlined, builder: () => const ActivitiesSectionScreen()),
    _NavItem(id: AppConstants.secTurkey, titleAr: '13. تجربة تركيا', titleEn: '13. Türkiye Exp', icon: Icons.flight_outlined, builder: () => const TurkeyExperienceSectionScreen()),
    _NavItem(id: AppConstants.secTerms, titleAr: '14. شروط الطلب والقفل', titleEn: '14. Terms & Lock', icon: Icons.gavel_outlined, builder: () => const TermsLockSectionScreen()),
    _NavItem(id: AppConstants.secPreferences, titleAr: '15. الرغبات (حتى 12)', titleEn: '15. Preferences', icon: Icons.format_list_numbered, builder: () => const PreferencesScreen()),
    _NavItem(id: AppConstants.secLetter, titleAr: '16. خطاب النية (3000)', titleEn: '16. Letter of Intent', icon: Icons.edit_note, builder: () => const LetterScreen()),
    _NavItem(id: AppConstants.secRecommendations, titleAr: '17. التوصيات (حتى 20)', titleEn: '17. Recommendations', icon: Icons.mark_email_read_outlined, builder: () => const RecommendationsScreen()),
    _NavItem(id: AppConstants.secDocuments, titleAr: '18. المستندات وOCR', titleEn: '18. Documents & OCR', icon: Icons.document_scanner_outlined, builder: () => const DocumentsScreen()),
    _NavItem(id: AppConstants.secInterviewLocation, titleAr: '19. مكان المقابلة', titleEn: '19. Interview Place', icon: Icons.location_on_outlined, builder: () => const InterviewLocationScreen()),
    _NavItem(id: AppConstants.secJointPrograms, titleAr: '20. برامج إضافية مشتركة', titleEn: '20. Joint Programs', icon: Icons.handshake_outlined, builder: () => const JointProgramsScreen()),
    _NavItem(id: AppConstants.secReview, titleAr: '21. المراجعة والإرسال', titleEn: '21. Review & Submit', icon: Icons.send_outlined, builder: () => const ReviewSubmitScreen()),
    _NavItem(id: 'exams', titleAr: 'محاكي الاختبارات (440 سؤال)', titleEn: 'Exam Simulator', icon: Icons.quiz_outlined, builder: () => const ExamsScreen(), hasStatus: false),
    _NavItem(id: 'interview_sim', titleAr: 'محاكي المقابلة الشخصية', titleEn: 'Interview Simulator', icon: Icons.mic_none_outlined, builder: () => const InterviewSimScreen(), hasStatus: false),
    _NavItem(id: 'results', titleAr: 'تقرير النتيجة (مونت كارلو)', titleEn: 'Final Results Report', icon: Icons.analytics_outlined, builder: () => const ResultsScreen(), hasStatus: false),
    _NavItem(id: 'admin', titleAr: 'لوحة الإدارة (PIN)', titleEn: 'Admin Panel (PIN)', icon: Icons.admin_panel_settings_outlined, builder: () => const AdminScreen(), hasStatus: false),
    _NavItem(id: 'settings', titleAr: 'الإعدادات والنسخ الاحتياطي', titleEn: 'Settings & Backup', icon: Icons.settings_outlined, builder: () => const SettingsScreen(), hasStatus: false),
  ];

  void _select(String id) {
    setState(() => _selectedId = id);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final statuses = ref.watch(sectionStatusesProvider);
    final lastSaved = ref.watch(lastSavedProvider);
    final current = _items.firstWhere((i) => i.id == _selectedId, orElse: () => _items.first);

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? current.titleAr : current.titleEn),
        actions: [
          if (lastSaved != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Center(
                child: Tooltip(
                  message: isAr ? 'تم الحفظ التلقائي' : 'Auto-saved',
                  child: const Icon(Icons.cloud_done_outlined, size: 19),
                ),
              ),
            ),
          IconButton(
            tooltip: isAr ? 'English / العربية' : 'Language',
            onPressed: () {
              ref.read(localeProvider.notifier).state =
                  isAr ? const Locale('en') : const Locale('ar');
            },
            icon: const Icon(Icons.language),
          ),
        ],
      ),
      drawer: Drawer(
        child: Column(
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [AppColors.primary, Color(0xFF1A6576)]),
              ),
              child: Align(
                alignment: AlignmentDirectional.bottomStart,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'محاكي المنحة التركية' : 'Scholarship Simulator',
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _LegendChip(color: AppColors.statusMissing, label: isAr ? 'ناقص' : 'Missing'),
                        _LegendChip(color: AppColors.statusOptional, label: isAr ? 'اختياري' : 'Opt'),
                        _LegendChip(color: AppColors.statusComplete, label: isAr ? 'مكتمل' : 'Done'),
                        _LegendChip(color: AppColors.statusReview, label: isAr ? 'مراجعة' : 'Review'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: _items.length,
                itemBuilder: (ctx, idx) {
                  final item = _items[idx];
                  final st = statuses[item.id];
                  final selected = item.id == _selectedId;
                  return ListTile(
                    dense: true,
                    selected: selected,
                    leading: Icon(item.icon, size: 20),
                    title: Text(isAr ? item.titleAr : item.titleEn, style: const TextStyle(fontSize: 13.5)),
                    trailing: item.hasStatus && st != null ? StatusDot(status: st) : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      _select(item.id);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          DisclaimerBanner(isArabic: isAr),
          Expanded(child: current.builder()),
        ],
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendChip({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 10.5)),
      ],
    );
  }
}

class _DashboardView extends ConsumerWidget {
  final ValueChanged<String> onSelect;
  const _DashboardView({required this.onSelect});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final draft = ref.watch(draftProvider);
    final statuses = ref.watch(sectionStatusesProvider);
    final elig = ref.watch(eligibilityProvider);
    final score = ref.watch(fileScoreProvider);
    final db = ref.watch(databaseProvider);

    final completedCount = statuses.values.where((s) => s == SectionStatus.complete).length;
    final missingCount = statuses.values.where((s) => s == SectionStatus.missingRequired).length;
    final reviewCount = statuses.values.where((s) => s == SectionStatus.needsReview).length;
    final progress = statuses.isEmpty ? 0.0 : completedCount / statuses.length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: draft.fullName.isEmpty
              ? (isAr ? 'مرحباً بك في المحاكي التدريبي' : 'Welcome to the Simulator')
              : (isAr ? 'أهلاً، ${draft.firstName}' : 'Welcome, ${draft.firstName}'),
          subtitle: isAr
              ? 'الأهلية: ${elig?.statusLabel(true) ?? "..."} • التشفير: ${db.cipherActive ? "SQLCipher نشط (${db.cipherVersion})" : "تشفير محلي جاهز"}'
              : 'Eligibility: ${elig?.statusLabel(false) ?? "..."} • DB: ${db.cipherActive ? "SQLCipher (${db.cipherVersion})" : "Local DB"}',
          icon: Icons.dashboard_outlined,
          isAr: isAr,
        ),
        // Progress Summary Row
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: isAr ? 'قوة الملف' : 'File Score',
                value: '${score?.totalFileScore.toStringAsFixed(1) ?? "0.0"} / 100',
                color: AppColors.primary,
                icon: Icons.assessment_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: isAr ? 'اكتمال الأقسام' : 'Completion',
                value: '$completedCount / ${statuses.length}',
                color: AppColors.statusComplete,
                icon: Icons.task_alt,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 10,
            backgroundColor: Colors.grey.withValues(alpha: 0.2),
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.statusComplete),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _CountBadge(color: AppColors.statusMissing, label: isAr ? 'ناقص إجباري: $missingCount' : 'Missing: $missingCount'),
            _CountBadge(color: AppColors.statusReview, label: isAr ? 'للمراجعة: $reviewCount' : 'Review: $reviewCount'),
            _CountBadge(color: AppColors.statusComplete, label: isAr ? 'مكتمل: $completedCount' : 'Done: $completedCount'),
          ],
        ),
        const SizedBox(height: 14),
        // Quick Actions
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton.icon(
              onPressed: () {
                ref.read(draftProvider.notifier).replace(SampleDataGenerator.buildSampleDraft());
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(isAr ? 'تم ملء بيانات تجريبية وهمية.' : 'Sample demo data filled.')),
                );
              },
              icon: const Icon(Icons.auto_fix_high, size: 18),
              label: Text(isAr ? 'املأ بيانات تجريبية' : 'Fill demo data'),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary),
            ),
            OutlinedButton.icon(
              onPressed: () => onSelect('exams'),
              icon: const Icon(Icons.quiz_outlined, size: 18),
              label: Text(isAr ? 'محاكي الاختبار' : 'Take Exam'),
            ),
            OutlinedButton.icon(
              onPressed: () => onSelect('interview_sim'),
              icon: const Icon(Icons.mic_none_outlined, size: 18),
              label: Text(isAr ? 'محاكي المقابلة' : 'Interview Sim'),
            ),
            OutlinedButton.icon(
              onPressed: () => onSelect('results'),
              icon: const Icon(Icons.analytics_outlined, size: 18),
              label: Text(isAr ? 'النتيجة ومونت كارلو' : 'Results & Odds'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        // File Score Breakdown Card
        if (score != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'تفصيل قوة الملف (معادلات تدريبية مقترحة)' : 'File Score Breakdown (Training Rubric)',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                  ),
                  const SizedBox(height: 10),
                  _BarRow(label: isAr ? 'الدرجات (35)' : 'Grades (35)', value: score.gradesScore, max: 35),
                  _BarRow(label: isAr ? 'الأنشطة الموثقة (15)' : 'Activities (15)', value: score.activitiesScore, max: 15),
                  _BarRow(label: isAr ? 'خطاب النية (25)' : 'Letter (25)', value: score.letterScore, max: 25),
                  _BarRow(label: isAr ? 'تناسق الرغبات (15)' : 'Coherence (15)', value: score.coherenceScore, max: 15),
                  _BarRow(label: isAr ? 'وضوح الأهداف (10)' : 'Goals (10)', value: score.goalClarityScore, max: 10),
                  if (score.bestRecommendation != null) ...[
                    const Divider(height: 16),
                    Text(
                      isAr
                          ? 'تقييم منفصل — أفضل خطاب توصية: ${score.bestRecommendation!.score.toStringAsFixed(1)} / 10 (لا يزيد بعدد الخطابات)'
                          : 'Separate score — Best recommendation: ${score.bestRecommendation!.score.toStringAsFixed(1)} / 10',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.tertiary),
                    ),
                  ],
                  SimulationDisclaimerNote(isAr: isAr),
                ],
              ),
            ),
          ),
        const SizedBox(height: 10),
        // Stage navigation shortcuts
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'الوصول السريع للأقسام' : 'Quick Section Jump',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _QuickChip(label: isAr ? 'الشخصية' : 'Personal', status: statuses[AppConstants.secPersonal]!, onTap: () => onSelect(AppConstants.secPersonal)),
                    _QuickChip(label: isAr ? 'التعليم' : 'Education', status: statuses[AppConstants.secEducation]!, onTap: () => onSelect(AppConstants.secEducation)),
                    _QuickChip(label: isAr ? 'الأنشطة' : 'Activities', status: statuses[AppConstants.secActivities]!, onTap: () => onSelect(AppConstants.secActivities)),
                    _QuickChip(label: isAr ? 'الرغبات' : 'Preferences', status: statuses[AppConstants.secPreferences]!, onTap: () => onSelect(AppConstants.secPreferences)),
                    _QuickChip(label: isAr ? 'خطاب النية' : 'Letter', status: statuses[AppConstants.secLetter]!, onTap: () => onSelect(AppConstants.secLetter)),
                    _QuickChip(label: isAr ? 'المستندات' : 'Documents', status: statuses[AppConstants.secDocuments]!, onTap: () => onSelect(AppConstants.secDocuments)),
                    _QuickChip(label: isAr ? 'المراجعة والإرسال' : 'Review', status: statuses[AppConstants.secReview]!, onTap: () => onSelect(AppConstants.secReview)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _StatCard({required this.label, required this.value, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 11.5)),
                  Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: color)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  final Color color;
  final String label;
  const _CountBadge({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _BarRow extends StatelessWidget {
  final String label;
  final double value;
  final double max;
  const _BarRow({required this.label, required this.value, required this.max});

  @override
  Widget build(BuildContext context) {
    final pct = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 12.5)),
              Text(value.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
            ],
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 7,
              backgroundColor: Colors.grey.withValues(alpha: 0.18),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  final String label;
  final SectionStatus status;
  final VoidCallback onTap;
  const _QuickChip({required this.label, required this.status, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: StatusDot(status: status, size: 10),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onPressed: onTap,
    );
  }
}
