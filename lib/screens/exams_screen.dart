import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/database.dart';
import '../models/app_models.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';

class ExamsScreen extends ConsumerStatefulWidget {
  const ExamsScreen({super.key});

  @override
  ConsumerState<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends ConsumerState<ExamsScreen> {
  String? _activeMode;
  List<BankQuestion> _questions = [];
  Map<int, int> _answers = {};
  int _remainingSeconds = 0;
  Timer? _timer;
  bool _submitted = false;
  int _elapsedSeconds = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  List<BankQuestion> _buildProfileReviewQuestions(ApplicationDraft d, AppConfigBundle cfg) {
    final city = d.interviewCity.isEmpty ? 'القاهرة' : d.interviewCity;
    final gpa = d.computeGradePercent().toStringAsFixed(1);
    final majorLabel = cfg.trackLabel(d.targetMajorTrack, true);
    final prefCount = d.preferenceProgramIds.length;
    return [
      BankQuestion(
        id: 'prof_1',
        category: 'profile_review',
        difficulty: 1,
        questionAr: 'في ملفك الحالي، ما المعدل المئوي الذي أدخلته للتقييم؟',
        questionEn: 'What GPA percentage is currently entered in your profile?',
        optionsAr: ['$gpa%', '${(d.computeGradePercent() - 5).clamp(0, 100).toStringAsFixed(1)}%', '65.0%', '100.0%'],
        optionsEn: ['$gpa%', '${(d.computeGradePercent() - 5).clamp(0, 100).toStringAsFixed(1)}%', '65.0%', '100.0%'],
        correctIndex: 0,
        explanationAr: 'مطابقة بياناتك تحميك من التناقض أثناء المقابلة الشخصية.',
        explanationEn: 'Knowing your own submitted GPA keeps interview answers consistent.',
      ),
      BankQuestion(
        id: 'prof_2',
        category: 'profile_review',
        difficulty: 1,
        questionAr: 'ما التخصص الأساسي المستهدف في ملفك الآن؟',
        questionEn: 'What is your current primary target track?',
        optionsAr: [majorLabel, 'الزراعة', 'الموسيقى', 'الطيران المدني'],
        optionsEn: [majorLabel, 'Agriculture', 'Music', 'Aviation'],
        correctIndex: 0,
        explanationAr: 'يجب أن يتطابق خطاب النية وإجابات المقابلة مع هذا المسار.',
        explanationEn: 'Align your letter and interview answers with this track.',
      ),
      BankQuestion(
        id: 'prof_3',
        category: 'profile_review',
        difficulty: 1,
        questionAr: 'كم عدد الرغبات المرتبة حالياً في طلبك التدريبي؟',
        questionEn: 'How many ranked preferences are currently in your draft?',
        optionsAr: ['$prefCount', '${prefCount + 3}', '${prefCount + 7}', '25'],
        optionsEn: ['$prefCount', '${prefCount + 3}', '${prefCount + 7}', '25'],
        correctIndex: 0,
        explanationAr: 'تذكّر الحد الأقصى 12 رغبة مرتبة بالأولوية.',
        explanationEn: 'Maximum allowed is 12 ranked preferences.',
      ),
      BankQuestion(
        id: 'prof_4',
        category: 'profile_review',
        difficulty: 1,
        questionAr: 'ما مدينة المقابلة التي اخترتها في القسم 19؟',
        questionEn: 'Which interview city did you select in Section 19?',
        optionsAr: [city, 'أوتوا', 'طوكيو', 'مدريد'],
        optionsEn: [city, 'Ottawa', 'Tokyo', 'Madrid'],
        correctIndex: 0,
        explanationAr: 'تأكد من مراجعة مكان المقابلة قبل الإرسال النهائي.',
        explanationEn: 'Always verify your interview city before final submission.',
      ),
    ];
  }

  void _startSession(String mode) {
    final cfg = ref.read(configProvider).valueOrNull;
    if (cfg == null) return;
    final rng = Random();
    List<BankQuestion> picked = [];
    int seconds = 900; // 15 min default for practice

    if (mode == 'full_exam') {
      final mathQ = cfg.questionBank.where((q) => q.category == 'math').toList()..shuffle(rng);
      final geoQ = cfg.questionBank.where((q) => q.category == 'geometry').toList()..shuffle(rng);
      final logQ = cfg.questionBank.where((q) => q.category == 'logic').toList()..shuffle(rng);
      picked = [...mathQ.take(12), ...geoQ.take(9), ...logQ.take(9)]..shuffle(rng);
      seconds = 3600; // Exact 60 minutes for 30 questions!
    } else if (mode == 'profile_review') {
      picked = _buildProfileReviewQuestions(ref.read(draftProvider), cfg);
      seconds = 300;
    } else {
      final pool = cfg.questionBank.where((q) => q.category == mode).toList()..shuffle(rng);
      picked = pool.take(10).toList();
      seconds = 600;
    }

    _timer?.cancel();
    setState(() {
      _activeMode = mode;
      _questions = picked;
      _answers = {};
      _remainingSeconds = seconds;
      _elapsedSeconds = 0;
      _submitted = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        t.cancel();
        _finishExam();
      } else {
        setState(() {
          _remainingSeconds--;
          _elapsedSeconds++;
        });
      }
    });
  }

  Future<void> _finishExam() async {
    _timer?.cancel();
    if (_questions.isEmpty) return;
    var correct = 0;
    final catTotals = <String, int>{};
    final catRight = <String, int>{};
    for (var i = 0; i < _questions.length; i++) {
      final q = _questions[i];
      catTotals[q.category] = (catTotals[q.category] ?? 0) + 1;
      if (_answers[i] == q.correctIndex) {
        correct++;
        catRight[q.category] = (catRight[q.category] ?? 0) + 1;
      }
    }
    final pct = (correct / _questions.length) * 100.0;
    final weakAreas = <String, double>{};
    for (final cat in catTotals.keys) {
      weakAreas[cat] = ((catRight[cat] ?? 0) / catTotals[cat]!) * 100.0;
    }

    if (_activeMode == 'full_exam') {
      ref.read(draftProvider.notifier).update((d) {
        d.latestExamScore = pct;
        d.examWeakAreas = weakAreas;
        if (d.timelineStage < 3) d.timelineStage = 3;
      }, immediate: true);
    }

    await ref.read(databaseProvider).saveExamResult(
          ExamHistoryCompanion.insert(
            mode: _activeMode ?? 'practice',
            scorePercent: pct,
            totalQuestions: _questions.length,
            correctCount: correct,
            durationSeconds: _elapsedSeconds,
            weakAreasJson: jsonEncode(weakAreas),
          ),
        );

    setState(() => _submitted = true);
  }

  String _formatTime(int s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final r = (s % 60).toString().padLeft(2, '0');
    return '$m:$r';
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final cfg = ref.watch(configProvider).valueOrNull;
    final d = ref.watch(draftProvider);
    if (cfg == null) return const Center(child: CircularProgressIndicator());

    if (_activeMode == null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeaderCard(
            title: isAr ? 'محاكي الاختبار والتدريب' : 'Exam & Practice Hub',
            subtitle: isAr
                ? 'بنك ${cfg.questionBank.length} سؤالاً أصلياً. المحاكي الكامل: 30 سؤالاً في 60 دقيقة (يمثل 30% من النتيجة النهائية).'
                : '${cfg.questionBank.length} original questions. Full exam: 30 Qs in 60 min (30% of final score).',
            icon: Icons.quiz_outlined,
            isAr: isAr,
          ),
          if (d.latestExamScore != null)
            Card(
              color: AppColors.primary.withValues(alpha: 0.08),
              child: ListTile(
                leading: const Icon(Icons.emoji_events_outlined, color: AppColors.primary),
                title: Text('${isAr ? "آخر درجة اختبار كامل:" : "Latest full exam:"} ${d.latestExamScore!.toStringAsFixed(1)}%'),
                subtitle: Text(
                  d.examWeakAreas.entries.map((e) => '${e.key}: ${e.value.toStringAsFixed(0)}%').join(' • '),
                ),
              ),
            ),
          _ModeCard(
            icon: Icons.timer_outlined,
            color: AppColors.primary,
            title: isAr ? 'المحاكي الكامل (30 سؤال • 60 دقيقة)' : 'Full Simulator (30 Qs • 60 min)',
            subtitle: isAr ? 'رياضيات + هندسة + منطق — يُستخدم في محاكاة مونت كارلو (30%)' : 'Math + Geometry + Logic (30% final weight)',
            onTap: () => _startSession('full_exam'),
          ),
          _ModeCard(
            icon: Icons.rule_folder_outlined,
            color: AppColors.secondary,
            title: isAr ? 'تدريب: شروط وقواعد المنحة' : 'Practice: Scholarship Rules',
            subtitle: isAr ? 'العمر، المعدل، المواعيد، البرامج المشتركة' : 'Age, GPA, deadlines, joint programs',
            onTap: () => _startSession('scholarship_rules'),
          ),
          _ModeCard(
            icon: Icons.public_outlined,
            color: AppColors.tertiary,
            title: isAr ? 'تدريب: معلومات عن تركيا والجامعات' : 'Practice: About Türkiye',
            subtitle: isAr ? 'المدن، الجغرافيا، YÖK وYTB وTÖMER' : 'Cities, geography, YÖK, YTB, TÖMER',
            onTap: () => _startSession('turkey_info'),
          ),
          _ModeCard(
            icon: Icons.abc,
            color: Colors.indigo,
            title: isAr ? 'تدريب: أساسيات اللغة الإنجليزية' : 'Practice: English Basics',
            subtitle: isAr ? 'القواعد والمفردات الأكاديمية' : 'Grammar & academic vocabulary',
            onTap: () => _startSession('english_basics'),
          ),
          _ModeCard(
            icon: Icons.engineering_outlined,
            color: Colors.teal,
            title: isAr ? 'تدريب: تخصصك المستهدف' : 'Practice: Your Target Major',
            subtitle: isAr ? 'أسئلة تأسيسية في مجال اختيارك' : 'Foundational questions in your field',
            onTap: () {
              final tr = d.targetMajorTrack;
              if (tr == 'medicine' || tr == 'dentistry' || tr == 'pharmacy') {
                _startSession('major_medicine');
              } else if (tr.contains('computer') || tr.contains('software')) {
                _startSession('major_computer');
              } else if (tr.contains('engineering') || tr == 'architecture') {
                _startSession('major_engineering');
              } else {
                _startSession('major_social');
              }
            },
          ),
          _ModeCard(
            icon: Icons.person_search_outlined,
            color: AppColors.statusReview,
            title: isAr ? 'مراجعة بيانات طلبك الشخصي' : 'Quiz on Your Own Application',
            subtitle: isAr ? 'أسئلة مولدة تلقائياً من ملفك لضمان الجاهزية للمقابلة' : 'Auto-generated from your draft',
            onTap: () => _startSession('profile_review'),
          ),
        ],
      );
    }

    // Active quiz / review screen
    final correctCount = _questions.asMap().entries.where((e) => _answers[e.key] == e.value.correctIndex).length;
    final pct = _questions.isEmpty ? 0.0 : (correctCount / _questions.length) * 100.0;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: AppColors.primary.withValues(alpha: 0.1),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () {
                  _timer?.cancel();
                  setState(() => _activeMode = null);
                },
                icon: const Icon(Icons.arrow_back),
                label: Text(isAr ? 'العودة' : 'Back'),
              ),
              Text(
                _submitted
                    ? '${isAr ? "النتيجة:" : "Score:"} $correctCount/${_questions.length} (${pct.toStringAsFixed(1)}%)'
                    : '⏱ ${_formatTime(_remainingSeconds)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              if (!_submitted)
                ElevatedButton(
                  onPressed: _finishExam,
                  child: Text(isAr ? 'إنهاء وتصحيح' : 'Finish'),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: _questions.length,
            itemBuilder: (ctx, i) {
              final q = _questions[i];
              final opts = isAr ? q.optionsAr : q.optionsEn;
              final chosen = _answers[i];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${i + 1}. ${isAr ? q.questionAr : q.questionEn}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 6),
                      ...opts.asMap().entries.map((oe) {
                        final optIdx = oe.key;
                        Color? tileColor;
                        if (_submitted) {
                          if (optIdx == q.correctIndex) {
                            tileColor = AppColors.statusComplete.withValues(alpha: 0.16);
                          } else if (chosen == optIdx && chosen != q.correctIndex) {
                            tileColor = AppColors.statusMissing.withValues(alpha: 0.14);
                          }
                        }
                        return Container(
                          color: tileColor,
                          child: RadioListTile<int>(
                            dense: true,
                            value: optIdx,
                            groupValue: chosen,
                            title: Text(oe.value, style: const TextStyle(fontSize: 13.5)),
                            onChanged: _submitted ? null : (v) => setState(() => _answers[i] = v!),
                          ),
                        );
                      }),
                      if (_submitted)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '💡 ${isAr ? q.explanationAr : q.explanationEn}',
                            style: const TextStyle(fontSize: 12.5, color: AppColors.tertiary, fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.14),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
