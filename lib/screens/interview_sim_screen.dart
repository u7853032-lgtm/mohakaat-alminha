import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/native_bridge.dart';
import '../core/theme.dart';
import '../models/app_models.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';

class InterviewSimScreen extends ConsumerStatefulWidget {
  const InterviewSimScreen({super.key});

  @override
  ConsumerState<InterviewSimScreen> createState() => _InterviewSimScreenState();
}

class _InterviewSimScreenState extends ConsumerState<InterviewSimScreen> {
  final Map<String, TextEditingController> _ctrls = {};
  bool _started = false;
  bool _recording = false;
  int _elapsedSeconds = 0;
  Timer? _timer;
  String? _savedAudioPath;
  double? _totalScore;
  Map<String, double>? _breakdown;

  List<InterviewQuestionTemplate> _buildQuestions(AppConfigBundle cfg, ApplicationDraft d) {
    final majorLabel = cfg.trackLabel(d.targetMajorTrack, true);
    final customAct = d.activities.isNotEmpty
        ? InterviewQuestionTemplate(
            id: 'custom_act',
            category: 'profile',
            questionAr: 'في ملفك ذكرت نشاط «${d.activities.first.title}». ما أصعب قرار اتخذته فيه وما النتيجة؟',
            questionEn: 'You listed "${d.activities.first.title}". What was the hardest decision and outcome?',
            keywords: ['قرار', 'نتيجة', 'فريق', 'تعلمت', 'ساعة', 'تحدي', 'decision', 'result', 'team'],
            tipAr: 'تحدث بدقة عن دورك الفعلي ولا تبالغ في الإنجازات.',
          )
        : InterviewQuestionTemplate(
            id: 'custom_major',
            category: 'profile',
            questionAr: 'اخترت مسار «$majorLabel» في رغباتك. ما المادة أو المشروع الذي أثبت جاهزيتك له؟',
            questionEn: 'You targeted "$majorLabel". Which subject or project proves your readiness?',
            keywords: [majorLabel, 'مشروع', 'دراسة', 'رياضيات', 'بحث', 'تطبيق', 'project', 'study'],
            tipAr: 'اربط بين درجاتك وميولك الحقيقية وخطة التخصص.',
          );
    return [...cfg.interviewQuestions, customAct];
  }

  void _start() {
    _timer?.cancel();
    setState(() {
      _started = true;
      _elapsedSeconds = 0;
      _totalScore = null;
      _breakdown = null;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _elapsedSeconds++);
    });
  }

  Future<void> _toggleRecording() async {
    if (_recording) {
      final path = await NativeBridge.stopRecording();
      setState(() {
        _recording = false;
        _savedAudioPath = path;
      });
    } else {
      try {
        await NativeBridge.startRecording('interview_${DateTime.now().millisecondsSinceEpoch}.m4a');
        setState(() => _recording = true);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('يرجى السماح بصلاحية الميكروفون للتسجيل الاختياري.')),
          );
        }
      }
    }
  }

  void _evaluateInterview(List<InterviewQuestionTemplate> qs) {
    _timer?.cancel();
    double clarity = 0;
    double academic = 0;
    double turkey = 0;
    double impact = 0;
    double comm = 0;

    for (final q in qs) {
      final text = (_ctrls[q.id]?.text ?? '').trim().toLowerCase();
      final lenFactor = (text.length / 180.0).clamp(0.0, 1.0);
      final kwHits = q.keywords.where((k) => text.contains(k.toLowerCase())).length;
      final kwFactor = (kwHits / 3.0).clamp(0.0, 1.0);
      final qScore = 0.45 * lenFactor + 0.55 * kwFactor;

      if (q.category == 'general' || q.category == 'closing') {
        clarity += qScore * 12.5;
      } else if (q.category == 'turkey' || q.category == 'adaptation') {
        turkey += qScore * 10.0;
      } else if (q.category == 'major') {
        impact += qScore * 20.0;
      } else {
        academic += qScore * 10.0;
      }
      comm += qScore * (15.0 / qs.length);
    }

    clarity = clarity.clamp(0.0, 25.0);
    academic = academic.clamp(0.0, 20.0);
    turkey = turkey.clamp(0.0, 20.0);
    impact = impact.clamp(0.0, 20.0);
    comm = comm.clamp(0.0, 15.0);
    final total = (clarity + academic + turkey + impact + comm).clamp(0.0, 100.0);
    final bd = {
      'clarity': clarity,
      'academic': academic,
      'turkey': turkey,
      'impact': impact,
      'communication': comm,
    };

    ref.read(draftProvider.notifier).update((d) {
      d.latestInterviewScore = total;
      d.interviewBreakdown = bd;
      if (d.timelineStage < 4) d.timelineStage = 4;
    }, immediate: true);

    setState(() {
      _totalScore = total;
      _breakdown = bd;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final cfg = ref.watch(configProvider).valueOrNull;
    final d = ref.watch(draftProvider);
    if (cfg == null) return const Center(child: CircularProgressIndicator());

    final qs = _buildQuestions(cfg, d);
    for (final q in qs) {
      _ctrls.putIfAbsent(q.id, () => TextEditingController());
    }

    final mm = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final ss = (_elapsedSeconds % 60).toString().padLeft(2, '0');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? 'محاكي المقابلة الشخصية (15–30 دقيقة)' : 'Interview Simulator (15–30 min)',
          subtitle: isAr
              ? 'أسئلة عامة + أسئلة مشتقة من ملفك. كتابة أو تسجيل صوتي محلي اختياري. التقييم من 100 (30% من النهائي).'
              : 'General + profile-based questions. Typed or optional local audio. Scored /100 (30% final weight).',
          icon: Icons.mic_none_outlined,
          isAr: isAr,
        ),
        if (!_started)
          ElevatedButton.icon(
            onPressed: _start,
            icon: const Icon(Icons.play_arrow),
            label: Text(isAr ? 'ابدأ جلسة المقابلة' : 'Start Interview Session'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
          )
        else ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('⏱ $mm:$ss / 30:00', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  OutlinedButton.icon(
                    onPressed: _toggleRecording,
                    icon: Icon(_recording ? Icons.stop : Icons.mic, color: _recording ? Colors.red : AppColors.primary),
                    label: Text(_recording ? (isAr ? 'إيقاف التسجيل' : 'Stop Rec') : (isAr ? 'تسجيل صوتي اختياري' : 'Optional Audio')),
                  ),
                ],
              ),
            ),
          ),
          if (_savedAudioPath != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${isAr ? "تم حفظ التسجيل محلياً على جهازك فقط." : "Audio saved locally on device."}',
                style: const TextStyle(fontSize: 12, color: AppColors.statusComplete),
              ),
            ),
          ...qs.asMap().entries.map((entry) {
            final i = entry.key;
            final q = entry.value;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${i + 1}. ${isAr ? q.questionAr : q.questionEn}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text('💡 ${q.tipAr}', style: const TextStyle(fontSize: 11.5, color: AppColors.tertiary)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _ctrls[q.id],
                      maxLines: 3,
                      decoration: InputDecoration(labelText: isAr ? 'إجابتك التدريبية' : 'Your response'),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: () => _evaluateInterview(qs),
            icon: const Icon(Icons.analytics_outlined),
            label: Text(isAr ? 'تقييم المقابلة وحفظ الدرجة (/100)' : 'Score Interview (/100)'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
          ),
        ],
        if (_totalScore != null && _breakdown != null) ...[
          const SizedBox(height: 14),
          Card(
            color: AppColors.primary.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${isAr ? "نتيجة المقابلة التدريبية:" : "Interview Score:"} ${_totalScore!.toStringAsFixed(1)} / 100',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const Divider(),
                  Text('${isAr ? "وضوح الهدف والتخصص" : "Clarity"}: ${_breakdown!["clarity"]!.toStringAsFixed(1)} / 25'),
                  Text('${isAr ? "التمكن الأكاديمي" : "Academic"}: ${_breakdown!["academic"]!.toStringAsFixed(1)} / 20'),
                  Text('${isAr ? "المعرفة بتركيا" : "Türkiye Fit"}: ${_breakdown!["turkey"]!.toStringAsFixed(1)} / 20'),
                  Text('${isAr ? "الأثر المستقبلي" : "Impact"}: ${_breakdown!["impact"]!.toStringAsFixed(1)} / 20'),
                  Text('${isAr ? "التواصل والترابط" : "Communication"}: ${_breakdown!["communication"]!.toStringAsFixed(1)} / 15'),
                  SimulationDisclaimerNote(isAr: isAr),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
