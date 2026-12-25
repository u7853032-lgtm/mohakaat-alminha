import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/app_models.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';

// --- Section 9: Languages ---
class LanguagesSectionScreen extends ConsumerWidget {
  const LanguagesSectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secLanguages];
    void upd(void Function(ApplicationDraft) fn) => ref.read(draftProvider.notifier).update(fn);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '9. اللغات' : '9. Languages',
          subtitle: isAr ? 'اللغة الأم، التركية، وأي لغات أخرى مع مستوى كل مهارة.' : 'Native, Turkish, and other languages with skill levels.',
          icon: Icons.translate,
          status: status,
          isAr: isAr,
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                TextFormField(
                  initialValue: d.nativeLanguage,
                  decoration: InputDecoration(labelText: isAr ? 'اللغة الأم *' : 'Native Language *'),
                  onChanged: (v) => upd((x) => x.nativeLanguage = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: d.turkishLevel,
                  decoration: InputDecoration(labelText: isAr ? 'مستوى اللغة التركية' : 'Turkish Level'),
                  items: const [
                    DropdownMenuItem(value: 'none', child: Text('لا يوجد (تشمل المنحة سنة تحضيرية مجانية)')),
                    DropdownMenuItem(value: 'A1', child: Text('A1 مبتدئ')),
                    DropdownMenuItem(value: 'A2', child: Text('A2')),
                    DropdownMenuItem(value: 'B1', child: Text('B1 متوسط')),
                    DropdownMenuItem(value: 'B2', child: Text('B2 فوق المتوسط')),
                    DropdownMenuItem(value: 'C1', child: Text('C1 متقدم (يعفي من التحضيرية)')),
                  ],
                  onChanged: (v) => upd((x) => x.turkishLevel = v ?? 'none'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: () {
            upd((x) => x.otherLanguages.add(LanguageEntry(language: 'الإنجليزية')));
          },
          icon: const Icon(Icons.add),
          label: Text(isAr ? 'إضافة لغة أخرى' : 'Add Another Language'),
        ),
        const SizedBox(height: 8),
        ...d.otherLanguages.asMap().entries.map((entry) {
          final idx = entry.key;
          final lang = entry.value;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: lang.language,
                          decoration: InputDecoration(labelText: isAr ? 'اسم اللغة' : 'Language'),
                          onChanged: (v) => upd((x) => x.otherLanguages[idx].language = v),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => upd((x) => x.otherLanguages.removeAt(idx)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _LvlDrop(label: isAr ? 'قراءة' : 'Read', value: lang.reading, onChanged: (v) => upd((x) => x.otherLanguages[idx].reading = v)),
                      _LvlDrop(label: isAr ? 'كتابة' : 'Write', value: lang.writing, onChanged: (v) => upd((x) => x.otherLanguages[idx].writing = v)),
                      _LvlDrop(label: isAr ? 'تحدث' : 'Speak', value: lang.speaking, onChanged: (v) => upd((x) => x.otherLanguages[idx].speaking = v)),
                      _LvlDrop(label: isAr ? 'استماع' : 'Listen', value: lang.listening, onChanged: (v) => upd((x) => x.otherLanguages[idx].listening = v)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: lang.certificate,
                          decoration: InputDecoration(labelText: isAr ? 'الشهادة (اختياري)' : 'Certificate'),
                          onChanged: (v) => upd((x) => x.otherLanguages[idx].certificate = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: lang.certificateScore,
                          decoration: InputDecoration(labelText: isAr ? 'الدرجة' : 'Score'),
                          onChanged: (v) => upd((x) => x.otherLanguages[idx].certificateScore = v),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _LvlDrop extends StatelessWidget {
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  const _LvlDrop({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 110,
      child: DropdownButtonFormField<String>(
        value: ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'].contains(value) ? value : 'B1',
        decoration: InputDecoration(labelText: label, isDense: true),
        items: ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']
            .map((l) => DropdownMenuItem(value: l, child: Text(l)))
            .toList(),
        onChanged: (v) => onChanged(v ?? 'B1'),
      ),
    );
  }
}

// --- Section 10: Experience ---
class ExperienceSectionScreen extends ConsumerWidget {
  const ExperienceSectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secExperience];
    void upd(void Function(ApplicationDraft) fn) => ref.read(draftProvider.notifier).update(fn);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '10. الخبرة العملية والتدريب' : '10. Work Experience',
          subtitle: isAr ? 'قسم اختياري لإضافة الخبرات السابقة أو الحالية.' : 'Optional section for current or past experience.',
          icon: Icons.work_outline,
          status: status,
          isAr: isAr,
        ),
        ElevatedButton.icon(
          onPressed: () => upd((x) => x.experiences.add(ExperienceEntry())),
          icon: const Icon(Icons.add),
          label: Text(isAr ? 'إضافة خبرة' : 'Add Experience'),
        ),
        const SizedBox(height: 8),
        ...d.experiences.asMap().entries.map((entry) {
          final i = entry.key;
          final exp = entry.value;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${isAr ? "خبرة" : "Exp"} #${i + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => upd((x) => x.experiences.removeAt(i))),
                    ],
                  ),
                  TextFormField(initialValue: exp.organization, decoration: InputDecoration(labelText: isAr ? 'الجهة' : 'Organization'), onChanged: (v) => upd((x) => x.experiences[i].organization = v)),
                  const SizedBox(height: 8),
                  TextFormField(initialValue: exp.role, decoration: InputDecoration(labelText: isAr ? 'المنصب' : 'Role'), onChanged: (v) => upd((x) => x.experiences[i].role = v)),
                  const SizedBox(height: 8),
                  TextFormField(initialValue: exp.country, decoration: InputDecoration(labelText: isAr ? 'الدولة' : 'Country'), onChanged: (v) => upd((x) => x.experiences[i].country = v)),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(isAr ? 'عمل حالي؟' : 'Current?'), value: exp.isCurrent, onChanged: (v) => upd((x) => x.experiences[i].isCurrent = v)),
                  Row(
                    children: [
                      Expanded(child: TextFormField(initialValue: exp.startDate, decoration: InputDecoration(labelText: isAr ? 'البداية' : 'Start'), onChanged: (v) => upd((x) => x.experiences[i].startDate = v))),
                      const SizedBox(width: 8),
                      Expanded(child: TextFormField(initialValue: exp.endDate, decoration: InputDecoration(labelText: isAr ? 'النهاية' : 'End'), onChanged: (v) => upd((x) => x.experiences[i].endDate = v))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(initialValue: exp.description, maxLines: 2, decoration: InputDecoration(labelText: isAr ? 'الوصف' : 'Description'), onChanged: (v) => upd((x) => x.experiences[i].description = v)),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      icon: Icon(exp.attachmentPath.isEmpty ? Icons.attach_file : Icons.check_circle, color: AppColors.primary),
                      label: Text(exp.attachmentPath.isEmpty ? (isAr ? 'إرفاق شهادة' : 'Attach') : (isAr ? 'تم الإرفاق' : 'Attached')),
                      onPressed: () async {
                        final res = await FilePicker.platform.pickFiles();
                        final path = res?.files.single.path;
                        if (path != null) upd((x) => x.experiences[i].attachmentPath = path);
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

// --- Section 11: International Tests ---
class InternationalTestsSectionScreen extends ConsumerWidget {
  const InternationalTestsSectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secTests];
    void upd(void Function(ApplicationDraft) fn) => ref.read(draftProvider.notifier).update(fn);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '11. الاختبارات الدولية' : '11. International Tests',
          subtitle: isAr ? 'SAT وIELTS وTOEFL وغيرها (اختياري لكنه يقوّي فرص البرامج الإنجليزية).' : 'SAT, IELTS, TOEFL, etc.',
          icon: Icons.workspace_premium_outlined,
          status: status,
          isAr: isAr,
        ),
        ElevatedButton.icon(
          onPressed: () => upd((x) => x.internationalTests.add(InternationalTestEntry())),
          icon: const Icon(Icons.add),
          label: Text(isAr ? 'إضافة اختبار دولي' : 'Add Test Score'),
        ),
        const SizedBox(height: 8),
        ...d.internationalTests.asMap().entries.map((entry) {
          final i = entry.key;
          final t = entry.value;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: ['SAT', 'IELTS', 'TOEFL', 'ACT', 'YÖS', 'Other'].contains(t.testName) ? t.testName : 'SAT',
                          decoration: InputDecoration(labelText: isAr ? 'الاختبار' : 'Test'),
                          items: ['SAT', 'IELTS', 'TOEFL', 'ACT', 'YÖS', 'Other']
                              .map((n) => DropdownMenuItem(value: n, child: Text(n)))
                              .toList(),
                          onChanged: (v) => upd((x) => x.internationalTests[i].testName = v ?? 'SAT'),
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => upd((x) => x.internationalTests.removeAt(i))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: TextFormField(initialValue: t.score, decoration: InputDecoration(labelText: isAr ? 'الدرجة' : 'Score'), onChanged: (v) => upd((x) => x.internationalTests[i].score = v))),
                      const SizedBox(width: 8),
                      Expanded(child: TextFormField(initialValue: t.maxScore, decoration: InputDecoration(labelText: isAr ? 'العظمى' : 'Max'), onChanged: (v) => upd((x) => x.internationalTests[i].maxScore = v))),
                      const SizedBox(width: 8),
                      Expanded(child: TextFormField(initialValue: t.date, decoration: InputDecoration(labelText: isAr ? 'التاريخ' : 'Date'), onChanged: (v) => upd((x) => x.internationalTests[i].date = v))),
                    ],
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      icon: Icon(t.attachmentPath.isEmpty ? Icons.attach_file : Icons.check_circle),
                      label: Text(t.attachmentPath.isEmpty ? (isAr ? 'إرفاق النتيجة' : 'Attach') : (isAr ? 'مرفق' : 'Attached')),
                      onPressed: () async {
                        final res = await FilePicker.platform.pickFiles();
                        final path = res?.files.single.path;
                        if (path != null) upd((x) => x.internationalTests[i].attachmentPath = path);
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

// --- Section 12: Activities (ZERO without proof!) ---
class ActivitiesSectionScreen extends ConsumerWidget {
  const ActivitiesSectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final score = ref.watch(fileScoreProvider);
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secActivities];
    void upd(void Function(ApplicationDraft) fn) => ref.read(draftProvider.notifier).update(fn);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '12. الأنشطة والإنجازات (15 نقطة)' : '12. Activities (15 pts)',
          subtitle: isAr
              ? 'كل نشاط من 8 نقاط (ارتباط، إثبات، عمق، حداثة). بدون إثبات = صفر! تُحسب أقوى 4 فقط.'
              : 'Each activity is /8. No proof = ZERO! Top 4 count toward /15.',
          icon: Icons.emoji_events_outlined,
          status: status,
          isAr: isAr,
        ),
        if (score != null)
          Card(
            color: AppColors.primary.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                isAr
                    ? 'درجة الأنشطة الحالية: ${score.activitiesScore.toStringAsFixed(1)} / 15'
                    : 'Current Activities Score: ${score.activitiesScore.toStringAsFixed(1)} / 15',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ElevatedButton.icon(
          onPressed: () => upd((x) => x.activities.add(ActivityEntry(id: const Uuid().v4(), date: '2026-01-01'))),
          icon: const Icon(Icons.add),
          label: Text(isAr ? 'إضافة نشاط / دورة / تطوع / جائزة' : 'Add Activity'),
        ),
        const SizedBox(height: 8),
        ...d.activities.asMap().entries.map((entry) {
          final i = entry.key;
          final a = entry.value;
          final hasProof = a.attachmentPath.trim().isNotEmpty;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: a.type,
                          decoration: InputDecoration(labelText: isAr ? 'النوع' : 'Type', isDense: true),
                          items: const [
                            DropdownMenuItem(value: 'course', child: Text('دورة تدريبية')),
                            DropdownMenuItem(value: 'volunteer', child: Text('عمل تطوعي')),
                            DropdownMenuItem(value: 'award', child: Text('جائزة / مسابقة')),
                            DropdownMenuItem(value: 'project', child: Text('مشروع')),
                            DropdownMenuItem(value: 'certificate', child: Text('شهادة')),
                            DropdownMenuItem(value: 'grant', child: Text('منحة سابقة')),
                          ],
                          onChanged: (v) => upd((x) => x.activities[i].type = v ?? 'project'),
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => upd((x) => x.activities.removeAt(i))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(initialValue: a.title, decoration: InputDecoration(labelText: isAr ? 'الاسم / العنوان' : 'Title'), onChanged: (v) => upd((x) => x.activities[i].title = v)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: TextFormField(initialValue: a.organization, decoration: InputDecoration(labelText: isAr ? 'الجهة' : 'Organization'), onChanged: (v) => upd((x) => x.activities[i].organization = v))),
                      const SizedBox(width: 8),
                      Expanded(child: TextFormField(initialValue: a.role, decoration: InputDecoration(labelText: isAr ? 'الدور' : 'Role'), onChanged: (v) => upd((x) => x.activities[i].role = v))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: TextFormField(initialValue: a.date, decoration: InputDecoration(labelText: isAr ? 'التاريخ (YYYY-MM-DD)' : 'Date'), onChanged: (v) => upd((x) => x.activities[i].date = v))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: a.hours.toString(),
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: isAr ? 'الساعات' : 'Hours'),
                          onChanged: (v) => upd((x) => x.activities[i].hours = int.tryParse(v) ?? 0),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(isAr ? 'مرتبط بالتخصص المستهدف؟' : 'Related to target major?'),
                    value: a.relatedToTargetMajor,
                    onChanged: (v) => upd((x) => x.activities[i].relatedToTargetMajor = v),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          hasProof
                              ? (isAr ? 'موثق بإثبات ✓' : 'Proof attached ✓')
                              : (isAr ? 'تحذير: بدون إثبات = صفر نقطة!' : 'Warning: No proof = 0 pts!'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: hasProof ? AppColors.statusComplete : AppColors.statusMissing,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.attach_file),
                        label: Text(hasProof ? (isAr ? 'تغيير الإثبات' : 'Change') : (isAr ? 'إرفاق إثبات' : 'Attach Proof')),
                        onPressed: () async {
                          final res = await FilePicker.platform.pickFiles();
                          final path = res?.files.single.path;
                          if (path != null) upd((x) => x.activities[i].attachmentPath = path);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

// --- Section 13: Türkiye Experience ---
class TurkeyExperienceSectionScreen extends ConsumerWidget {
  const TurkeyExperienceSectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secTurkey];
    void upd(void Function(ApplicationDraft) fn) => ref.read(draftProvider.notifier).update(fn);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '13. تجربة تركيا' : '13. Türkiye Experience',
          subtitle: isAr ? 'الزيارات السابقة أو الإقامة وكيف عرفت بالمنحة.' : 'Prior visits, residency, and referral info.',
          icon: Icons.flight_outlined,
          status: status,
          isAr: isAr,
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(isAr ? 'هل زرت تركيا من قبل؟' : 'Visited Türkiye before?'), value: d.visitedTurkey, onChanged: (v) => upd((x) => x.visitedTurkey = v)),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(isAr ? 'هل أقمت في تركيا سابقاً؟' : 'Lived in Türkiye before?'), value: d.livedInTurkey, onChanged: (v) => upd((x) => x.livedInTurkey = v)),
                if (d.visitedTurkey || d.livedInTurkey)
                  TextFormField(initialValue: d.turkeyVisitReason, decoration: InputDecoration(labelText: isAr ? 'السبب والمدة' : 'Reason & duration'), onChanged: (v) => upd((x) => x.turkeyVisitReason = v)),
                const SizedBox(height: 10),
                TextFormField(initialValue: d.howHeardAboutScholarship, decoration: InputDecoration(labelText: isAr ? 'كيف عرفت بالمنحة؟' : 'How did you hear about it?'), onChanged: (v) => upd((x) => x.howHeardAboutScholarship = v)),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(isAr ? 'هل حصلت على منحة تركية سابقة؟' : 'Previous Turkish scholarship?'), value: d.previousScholarship, onChanged: (v) => upd((x) => x.previousScholarship = v)),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(isAr ? 'هل لديك حساب بوابة أو رابطة خريجين؟' : 'Existing portal/alumni account?'), value: d.hasPortalOrAlumniAccount, onChanged: (v) => upd((x) => x.hasPortalOrAlumniAccount = v)),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(isAr ? 'هل لديك أقارب في تركيا؟' : 'Relatives in Türkiye?'), value: d.hasRelativesInTurkey, onChanged: (v) => upd((x) => x.hasRelativesInTurkey = v)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// --- Section 14: Terms & Personal Data Lock ---
class TermsLockSectionScreen extends ConsumerWidget {
  const TermsLockSectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secTerms];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '14. شروط الطلب وقفل البيانات' : '14. Application Terms & Lock',
          subtitle: isAr
              ? 'بعد الموافقة وبدء الطلب تُقفل البيانات الشخصية. تعديلها يتطلب إلغاء المسودة بتأكيد.'
              : 'Personal data locks once you accept terms and start the application.',
          icon: Icons.gavel_outlined,
          status: status,
          isAr: isAr,
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'شروط المحاكاة الأساسية:' : 'Core Simulation Terms:',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 8),
                Text(isAr
                    ? '1. هذا التطبيق محاكاة تدريبية غير رسمية ولا يُرسل أي طلب فعلي.\n'
                        '2. جميع الأوزان والمقاعد والترتيب النموذجي والمتقدمين الوهميين للتدريب فقط.\n'
                        '3. بموافقتك تُقفل بيانات القسم الشخصي لمحاكاة قفل البوابة الحقيقية.\n'
                        '4. يمكنك إلغاء المسودة وإعادة فتح القفل في أي وقت بعد التأكيد.'
                    : '1. Unofficial simulator; submits no real application.\n'
                        '2. All weights, seats, and synthetic cohorts are for practice only.\n'
                        '3. Accepting locks Section 5 personal data to mirror real portal behavior.\n'
                        '4. You may cancel the draft to unlock editing at any time.'),
                const SizedBox(height: 12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: d.termsAccepted,
                  title: Text(isAr ? 'أوافق على الشروط وأبدأ الطلب التدريبي (يقفل البيانات الشخصية)' : 'I agree and start (locks personal data)'),
                  onChanged: d.personalDataLocked
                      ? null
                      : (v) {
                          if (v == true) {
                            ref.read(draftProvider.notifier).update((x) {
                              x.termsAccepted = true;
                              x.personalDataLocked = true;
                            }, immediate: true);
                          }
                        },
                ),
                if (d.personalDataLocked) ...[
                  const Divider(height: 20),
                  Row(
                    children: [
                      const Icon(Icons.lock, color: AppColors.statusReview),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isAr ? 'البيانات الشخصية مقفلة حالياً.' : 'Personal data is currently locked.',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.statusReview),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red)),
                    icon: const Icon(Icons.lock_open),
                    label: Text(isAr ? 'إلغاء المسودة وفك قفل البيانات الشخصية' : 'Cancel draft & unlock personal data'),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(isAr ? 'تأكيد إلغاء المسودة' : 'Confirm draft cancellation'),
                          content: Text(isAr
                              ? 'هل أنت متأكد من إلغاء حالة الطلب الحالية لفك قفل البيانات الشخصية؟ سيتم الاحتفاظ بنصوصك ومرفقاتك.'
                              : 'Are you sure you want to unlock personal data by resetting submission/terms state?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(isAr ? 'تراجع' : 'Cancel')),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: Text(isAr ? 'تأكيد فك القفل' : 'Confirm Unlock'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) {
                        ref.read(draftProvider.notifier).update((x) {
                          x.termsAccepted = false;
                          x.personalDataLocked = false;
                          x.isSubmitted = false;
                        }, immediate: true);
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
