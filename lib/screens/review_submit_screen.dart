import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import '../core/constants.dart';
import '../core/native_bridge.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../services/pdf_service.dart';
import '../widgets/common_widgets.dart';

class ReviewSubmitScreen extends ConsumerWidget {
  const ReviewSubmitScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final cfg = ref.watch(configProvider).valueOrNull;
    final elig = ref.watch(eligibilityProvider);
    final score = ref.watch(fileScoreProvider);
    final statuses = ref.watch(sectionStatusesProvider);
    if (cfg == null || elig == null || score == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final missingRequired = statuses.entries
        .where((e) => e.key != AppConstants.secReview && e.value == SectionStatus.missingRequired)
        .map((e) => e.key)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '21. المراجعة والإرسال التدريبي' : '21. Review & Submit (Practice)',
          subtitle: isAr
              ? 'راجع كل النواقص ثم أصدر رقم طلب وهمي وملف PDF عربي بعلامة «تدريبي».'
              : 'Check missing items, generate a fake app number, and export Arabic PDF stamped PRACTICE.',
          icon: Icons.send_outlined,
          status: statuses[AppConstants.secReview],
          isAr: isAr,
        ),
        if (d.isSubmitted)
          Card(
            color: AppColors.statusComplete.withValues(alpha: 0.12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.verified, color: AppColors.statusComplete, size: 40),
                  const SizedBox(height: 6),
                  Text(
                    isAr ? 'تم الإرسال التدريبي بنجاح (لا يُرسل طلب حقيقي)' : 'Practice submission completed',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.statusComplete),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    '${isAr ? "رقم الطلب الوهمي:" : "Mock App #:"} ${d.applicationNumber}',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isAr ? 'ملخص الملف التدريبي' : 'Application Summary', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const Divider(),
                _Row(isAr ? 'الاسم الكامل' : 'Full Name', d.fullName.isEmpty ? '—' : d.fullName),
                _Row(isAr ? 'حالة الأهلية' : 'Eligibility', elig.statusLabel(isAr)),
                _Row(isAr ? 'المعدل المئوي' : 'GPA %', '${d.computeGradePercent().toStringAsFixed(1)}%'),
                _Row(isAr ? 'الرغبات' : 'Preferences', '${d.preferenceProgramIds.length} / 12'),
                _Row(isAr ? 'خطاب النية' : 'Letter', '${d.letterOfIntent.length} / 3000'),
                _Row(isAr ? 'الأنشطة الموثقة' : 'Verified Activities', '${d.activities.where((a) => a.attachmentPath.isNotEmpty).length} / ${d.activities.length}'),
                _Row(isAr ? 'التوصيات الورقية' : 'Recommendations', '${d.recommendations.length} / 20'),
                _Row(isAr ? 'قوة الملف (مقترح)' : 'File Score', '${score.totalFileScore.toStringAsFixed(1)} / 100'),
                if (score.bestRecommendation != null)
                  _Row(isAr ? 'أفضل توصية (منفصل)' : 'Best Rec (/10)', '${score.bestRecommendation!.score.toStringAsFixed(1)} / 10'),
              ],
            ),
          ),
        ),
        if (missingRequired.isNotEmpty)
          Card(
            color: AppColors.statusMissing.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'نواقص إجبارية قبل الإرسال (${missingRequired.length}):' : 'Missing required sections (${missingRequired.length}):',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.statusMissing),
                  ),
                  const SizedBox(height: 4),
                  Text(missingRequired.join(' • '), style: const TextStyle(fontSize: 12.5)),
                ],
              ),
            ),
          ),
        Card(
          child: CheckboxListTile(
            value: d.finalDeclarationAccepted,
            onChanged: (v) => ref.read(draftProvider.notifier).update((x) => x.finalDeclarationAccepted = v ?? false),
            title: Text(
              isAr
                  ? 'أُقرّ أن جميع البيانات المعبّأة في هذه المحاكاة التدريبية صحيحة أو تجريبية، وأعلم أنه لا يُرسل أي طلب حقيقي.'
                  : 'I declare this is a practice submission and no real application is sent.',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          icon: const Icon(Icons.check_circle_outline),
          label: Text(isAr ? 'إرسال الطلب التدريبي وإصدار رقم وهمي' : 'Submit Practice Application'),
          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
          onPressed: () async {
            if (!d.finalDeclarationAccepted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(isAr ? 'يرجى تأكيد الإقرار أولاً.' : 'Please accept the declaration first.')),
              );
              return;
            }
            final fakeNum = 'SIM-2027-${100000 + Random().nextInt(899999)}';
            ref.read(draftProvider.notifier).update((x) {
              x.isSubmitted = true;
              x.personalDataLocked = true;
              x.termsAccepted = true;
              x.applicationNumber = fakeNum;
              if (x.timelineStage < 1) x.timelineStage = 1;
            }, immediate: true);
            await ref.read(databaseProvider).logEvent('practice_submit', 'Mock application generated: $fakeNum');
            await NativeBridge.showNotification(
              id: 2027,
              title: isAr ? 'تم الإرسال التدريبي' : 'Practice Submitted',
              body: isAr ? 'رقمك الوهمي: $fakeNum — يمكنك الآن تسريع الزمن لعرض النتيجة.' : 'Mock ID: $fakeNum',
            );
          },
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text(isAr ? 'تصدير / طباعة ملخص الطلب PDF (تدريبي)' : 'Export Arabic PDF (PRACTICE)'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
          onPressed: () async {
            final bytes = await PdfService.buildApplicationPdf(
              draft: d,
              config: cfg,
              eligibility: elig,
              breakdown: score,
            );
            await Printing.layoutPdf(onLayout: (_) async => bytes);
          },
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final String k;
  final String v;
  const _Row(this.k, this.v);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(fontSize: 13)),
          Text(v, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }
}
