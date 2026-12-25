import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../services/ai_proxy_service.dart';
import '../services/scoring_engine.dart';
import '../widgets/common_widgets.dart';

class LetterScreen extends ConsumerStatefulWidget {
  const LetterScreen({super.key});

  @override
  ConsumerState<LetterScreen> createState() => _LetterScreenState();
}

class _LetterScreenState extends ConsumerState<LetterScreen> {
  late final TextEditingController _letterCtrl;
  late final TextEditingController _notesCtrl;
  bool _evaluating = false;

  @override
  void initState() {
    super.initState();
    final d = ref.read(draftProvider);
    _letterCtrl = TextEditingController(text: d.letterOfIntent);
    _notesCtrl = TextEditingController(text: d.letterNotes);
  }

  @override
  void dispose() {
    _letterCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _evaluate() async {
    final cfg = ref.read(configProvider).valueOrNull;
    if (cfg == null) return;
    setState(() => _evaluating = true);
    final res = await AiProxyService.evaluateLetter(
      draft: ref.read(draftProvider),
      config: cfg,
      settings: ref.read(aiSettingsProvider),
    );
    ref.read(letterEvaluationOverrideProvider.notifier).state = res;
    if (mounted) setState(() => _evaluating = false);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final cfg = ref.watch(configProvider).valueOrNull;
    final maxChars = cfg?.eligibility.maxStatementChars ?? 3000;
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secLetter];
    final aiSettings = ref.watch(aiSettingsProvider);
    final eval = ref.watch(letterEvaluationOverrideProvider) ??
        ScoringEngine.evaluateLetterLocally(
          _letterCtrl.text,
          majorLabel: cfg?.trackLabel(ref.read(draftProvider).targetMajorTrack, true) ?? '',
        );

    final len = _letterCtrl.text.length;
    final overLimit = len > maxChars;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '16. خطاب النية (نص داخل التطبيق)' : '16. Letter of Intent (in-app text)',
          subtitle: isAr
              ? 'يُكتب هنا فقط ولا يُرفع كملف. الحد الأقصى $maxChars حرف مع حفظ تلقائي.'
              : 'Typed directly here (no file upload). Max $maxChars chars with auto-save.',
          icon: Icons.edit_note,
          status: status,
          isAr: isAr,
        ),
        // Guiding checklist
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'إرشادات الكتابة (لا تكتب إنجازات غير حقيقية):' : 'Writing guidelines (truthful only):',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr
                      ? '• لماذا اخترت هذا التخصص؟  • ما خلفيتك وتجاربك فيه؟\n• لماذا تركيا؟  • ما أهدافك بعد التخرج؟  • كيف ستفيد بلدك؟'
                      : '• Why this major?  • Your background & examples\n• Why Türkiye?  • Post-graduation goals  • Home-country impact',
                  style: const TextStyle(fontSize: 12.5, height: 1.45),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _letterCtrl,
          maxLines: 12,
          inputFormatters: [LengthLimitingTextInputFormatter(maxChars)],
          decoration: InputDecoration(
            labelText: isAr ? 'نص خطاب النية' : 'Letter of Intent Text',
            alignLabelWithHint: true,
            helperText: '$len / $maxChars ${isAr ? "حرف" : "chars"}',
            helperStyle: TextStyle(
              color: overLimit ? Colors.red : (len >= 1000 ? AppColors.statusComplete : AppColors.secondary),
              fontWeight: FontWeight.bold,
            ),
          ),
          onChanged: (v) {
            ref.read(draftProvider.notifier).update((x) => x.letterOfIntent = v);
            ref.read(letterEvaluationOverrideProvider.notifier).state = null;
            setState(() {});
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _notesCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: isAr ? 'ملاحظات إضافية (اختياري)' : 'Additional notes (optional)',
          ),
          onChanged: (v) => ref.read(draftProvider.notifier).update((x) => x.letterNotes = v),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: _evaluating ? null : _evaluate,
          icon: _evaluating
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.auto_awesome),
          label: Text(
            aiSettings.isConfigured && aiSettings.explicitConsent
                ? (isAr ? 'تقييم عبر AI Proxy (بعد حذف الأسماء)' : 'Evaluate via AI Proxy')
                : (isAr ? 'تقييم خطاب النية (${AppConstants.localEvalLabelAr})' : 'Evaluate (${AppConstants.localEvalLabelEn})'),
          ),
          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
        ),
        const SizedBox(height: 12),
        // Detailed rubric card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isAr ? eval.sourceLabelAr : eval.sourceLabelEn,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.primary),
                    ),
                    Chip(
                      label: Text('${eval.total.toStringAsFixed(1)} / 25', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                      backgroundColor: AppColors.primary,
                    ),
                  ],
                ),
                const Divider(),
                ...eval.criteria.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(isAr ? c.labelAr : c.labelEn, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                            Text('${c.score.toStringAsFixed(1)} / 5', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Text(c.reasonAr, style: const TextStyle(fontSize: 12.5)),
                        if (c.citedSentence.isNotEmpty)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.grey.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text('«${c.citedSentence}»', style: const TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic)),
                          ),
                        Text('💡 ${c.suggestionAr}', style: const TextStyle(fontSize: 12, color: AppColors.tertiary)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
