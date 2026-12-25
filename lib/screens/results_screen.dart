import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../services/pdf_service.dart';
import '../services/simulation_engine.dart';
import '../widgets/common_widgets.dart';

class ResultsScreen extends ConsumerStatefulWidget {
  const ResultsScreen({super.key});

  @override
  ConsumerState<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends ConsumerState<ResultsScreen> {
  bool _running = false;

  Future<void> _runSimulation() async {
    final cfg = ref.read(configProvider).valueOrNull;
    final b = ref.read(fileScoreProvider);
    final elig = ref.read(eligibilityProvider);
    if (cfg == null || b == null || elig == null) return;
    setState(() => _running = true);
    await Future.delayed(const Duration(milliseconds: 50));
    final report = SimulationEngine.runMonteCarlo(
      draft: ref.read(draftProvider),
      breakdown: b,
      config: cfg,
      isEligible: elig.canProceed,
    );
    ref.read(simulationReportProvider.notifier).state = report;
    ref.read(draftProvider.notifier).update((d) => d.timelineStage = 5, immediate: true);
    if (mounted) setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final cfg = ref.watch(configProvider).valueOrNull;
    final report = ref.watch(simulationReportProvider);
    final stages = isAr
        ? ['مسودة', 'إرسال تدريبي', 'فحص الملفات', 'الاختبار المعرفي', 'المقابلة الشخصية', 'النتيجة النهائية']
        : ['Draft', 'Submitted', 'Screening', 'Exam', 'Interview', 'Final Result'];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? 'تقرير النتيجة النهائي ومونت كارلو' : 'Final Results & Monte Carlo',
          subtitle: isAr
              ? 'تشغيل التوزيع 1000 مرة مع تغيير المنافسين الوهميين، مع تحليل ماذا يرفع نسبتك.'
              : 'Runs allocation 1,000 times with resampled synthetic cohorts and what-if deltas.',
          icon: Icons.analytics_outlined,
          isAr: isAr,
        ),
        // Timeline + Fast-Forward button
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(isAr ? 'الخط الزمني للرحلة' : 'Application Timeline', style: const TextStyle(fontWeight: FontWeight.bold)),
                    TextButton.icon(
                      onPressed: d.timelineStage >= 5
                          ? null
                          : () {
                              ref.read(draftProvider.notifier).update((x) => x.timelineStage = 5, immediate: true);
                              _runSimulation();
                            },
                      icon: const Icon(Icons.fast_forward),
                      label: Text(isAr ? 'تسريع الزمن' : 'Fast Forward'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: stages.asMap().entries.map((e) {
                    final done = e.key <= d.timelineStage;
                    return Chip(
                      avatar: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, size: 16, color: done ? AppColors.statusComplete : Colors.grey),
                      label: Text(e.value, style: const TextStyle(fontSize: 11.5)),
                      visualDensity: VisualDensity.compact,
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _running ? null : _runSimulation,
          icon: _running
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.casino_outlined),
          label: Text(isAr ? 'شغّل محاكاة مونت كارلو (1000 جولة)' : 'Run 1,000-Trial Monte Carlo'),
          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
        ),
        if (report != null) ...[
          const SizedBox(height: 14),
          // Acceptance / Rejection Cards
          Row(
            children: [
              Expanded(
                child: Card(
                  color: AppColors.statusComplete.withValues(alpha: 0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Text(isAr ? 'نسبة القبول في المحاكاة' : 'Acceptance Odds', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(
                          '${report.acceptancePct.toStringAsFixed(1)}%',
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.statusComplete),
                        ),
                        Text('${report.acceptedRuns} / ${report.runs}', style: const TextStyle(fontSize: 11)),
                        SimulationDisclaimerNote(isAr: isAr),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Card(
                  color: AppColors.statusMissing.withValues(alpha: 0.08),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Text(isAr ? 'نسبة الرفض في المحاكاة' : 'Rejection Odds', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(
                          '${report.rejectionPct.toStringAsFixed(1)}%',
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.statusMissing),
                        ),
                        Text('${report.runs - report.acceptedRuns} / ${report.runs}', style: const TextStyle(fontSize: 11)),
                        SimulationDisclaimerNote(isAr: isAr),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          // Percentile + placement details
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr
                        ? 'ترتيبك المئيني: أعلى من ${report.percentileRank.toStringAsFixed(1)}% من المتقدمين الوهميين'
                        : 'Percentile: higher than ${report.percentileRank.toStringAsFixed(1)}% of synthetic applicants',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  Text(
                    isAr
                        ? 'الدعوة للمقابلة: ${report.interviewInvitePct.toStringAsFixed(1)}% • درجتك النهائية (40/30/30): ${report.userFinalScore.toStringAsFixed(1)}/100'
                        : 'Interview invite: ${report.interviewInvitePct.toStringAsFixed(1)}% • Final (40/30/30): ${report.userFinalScore.toStringAsFixed(1)}/100',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  if (report.sampleRun.assignedProgramId != null && cfg != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${isAr ? "نتيجة الجولة النموذجية (بذرة ${report.seed}): قُبلت في رغبتك #${report.sampleRun.assignedPreferenceOrder} — " : "Sample Run: "}${cfg.programById(report.sampleRun.assignedProgramId!)?.nameAr ?? report.sampleRun.assignedProgramId}',
                        style: const TextStyle(color: AppColors.statusComplete, fontWeight: FontWeight.bold, fontSize: 12.5),
                      ),
                    ),
                  SimulationDisclaimerNote(isAr: isAr),
                ],
              ),
            ),
          ),
          // Comparison Bar Chart (fl_chart)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(isAr ? 'مقارنتك بالمتوسط وبالمقبولين (وهميين)' : 'You vs Cohort Avg vs Admitted', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 210,
                    child: BarChart(
                      BarChartData(
                        maxY: 100,
                        barGroups: [
                          _group(0, report.userFileScore, report.avgFileAll, report.avgFileAdmitted),
                          _group(1, report.userExamScore, report.avgExamAll, report.avgExamAdmitted),
                          _group(2, report.userInterviewScore, report.avgInterviewAll, report.avgInterviewAdmitted),
                        ],
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                final labels = isAr ? ['الملف', 'الاختبار', 'المقابلة'] : ['File', 'Exam', 'Interview'];
                                return Text(labels[v.toInt()], style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold));
                              },
                            ),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _LegendDot(color: AppColors.primary, text: isAr ? 'درجتك' : 'You'),
                      const SizedBox(width: 12),
                      _LegendDot(color: Colors.grey, text: isAr ? 'المتوسط' : 'Avg'),
                      const SizedBox(width: 12),
                      _LegendDot(color: AppColors.statusComplete, text: isAr ? 'المقبولون' : 'Admitted'),
                    ],
                  ),
                  SimulationDisclaimerNote(isAr: isAr),
                ],
              ),
            ),
          ),
          // Missing items by impact
          if (report.missingItems.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isAr ? 'إيه اللي ناقصك؟ (مرتب حسب التأثير)' : 'Missing items by impact', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                    const Divider(),
                    ...report.missingItems.map((m) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.priority_high, color: m.impactLevel == 'high' ? AppColors.statusMissing : AppColors.secondary),
                          title: Text(m.titleAr, style: const TextStyle(fontSize: 13)),
                          trailing: Text('+${m.estimatedGainPts.toStringAsFixed(0)} ${isAr ? "نقطة" : "pts"}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        )),
                    SimulationDisclaimerNote(isAr: isAr),
                  ],
                ),
              ),
            ),
          // Ethical What-Ifs
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(isAr ? 'إيه اللي يزود نسبتك؟ (تحسينات حقيقية وممكنة فقط)' : 'What boosts your odds? (Ethical changes)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                  const Divider(),
                  ...report.whatIfs.map((w) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.trending_up, color: AppColors.statusComplete),
                        title: Text(isAr ? w.titleAr : w.titleEn, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle: Text(w.detailAr, style: const TextStyle(fontSize: 11.5)),
                        trailing: Text(
                          '${w.deltaPct >= 0 ? "+" : ""}${w.deltaPct.toStringAsFixed(1)}%',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.statusComplete, fontSize: 14),
                        ),
                      )),
                  SimulationDisclaimerNote(isAr: isAr),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: Text(isAr ? 'تصدير تقرير النتيجة النهائي PDF (تدريبي)' : 'Export Final Report PDF'),
            onPressed: () async {
              final bytes = await PdfService.buildSimulationReportPdf(draft: d, report: report);
              await Printing.layoutPdf(onLayout: (_) async => bytes);
            },
          ),
        ],
      ],
    );
  }

  BarChartGroupData _group(int x, double user, double avg, double adm) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(toY: user.clamp(0, 100), color: AppColors.primary, width: 14, borderRadius: BorderRadius.circular(4)),
        BarChartRodData(toY: avg.clamp(0, 100), color: Colors.grey, width: 14, borderRadius: BorderRadius.circular(4)),
        BarChartRodData(toY: adm.clamp(0, 100), color: AppColors.statusComplete, width: 14, borderRadius: BorderRadius.circular(4)),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String text;
  const _LegendDot({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 11.5)),
      ],
    );
  }
}
