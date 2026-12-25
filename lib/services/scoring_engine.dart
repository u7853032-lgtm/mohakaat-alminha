import 'dart:math';
import '../core/constants.dart';
import '../models/app_models.dart';

class LetterCriterionDetail {
  final String key;
  final String labelAr;
  final String labelEn;
  final double score; // 0..5
  final String reasonAr;
  final String citedSentence;
  final String suggestionAr;

  const LetterCriterionDetail({
    required this.key,
    required this.labelAr,
    required this.labelEn,
    required this.score,
    required this.reasonAr,
    required this.citedSentence,
    required this.suggestionAr,
  });
}

class LetterEvaluationResult {
  final double total; // 0..25
  final String sourceLabelAr;
  final String sourceLabelEn;
  final bool usedAi;
  final List<LetterCriterionDetail> criteria;

  const LetterEvaluationResult({
    required this.total,
    required this.sourceLabelAr,
    required this.sourceLabelEn,
    required this.usedAi,
    required this.criteria,
  });
}

class RecommendationScoreResult {
  final String letterId;
  final String authorName;
  final double score; // 0..10
  final double familiarity; // 0..3
  final double examples; // 0..3
  final double signatureContact; // 0..2
  final double relevance; // 0..2

  const RecommendationScoreResult({
    required this.letterId,
    required this.authorName,
    required this.score,
    required this.familiarity,
    required this.examples,
    required this.signatureContact,
    required this.relevance,
  });
}

class ActivityScoreItem {
  final String title;
  final double relevance; // 0..2
  final double proof; // 0..2
  final double depth; // 0..2
  final double recency; // 0..2
  final double total; // 0..8 (0 if no proof!)

  const ActivityScoreItem({
    required this.title,
    required this.relevance,
    required this.proof,
    required this.depth,
    required this.recency,
    required this.total,
  });
}

class FileScoreBreakdown {
  final double gradesScore; // /35
  final double activitiesScore; // /15
  final double letterScore; // /25
  final double coherenceScore; // /15
  final double goalClarityScore; // /10
  final double totalFileScore; // /100
  final bool isBelowMinGrade;
  final double requiredMinGrade;
  final List<ActivityScoreItem> activityDetails;
  final LetterEvaluationResult letterEvaluation;
  final RecommendationScoreResult? bestRecommendation;
  final int compatiblePreferencesCount;
  final int totalPreferencesCount;

  const FileScoreBreakdown({
    required this.gradesScore,
    required this.activitiesScore,
    required this.letterScore,
    required this.coherenceScore,
    required this.goalClarityScore,
    required this.totalFileScore,
    required this.isBelowMinGrade,
    required this.requiredMinGrade,
    required this.activityDetails,
    required this.letterEvaluation,
    required this.bestRecommendation,
    required this.compatiblePreferencesCount,
    required this.totalPreferencesCount,
  });
}

class ScoringEngine {
  /// Formula: 35 × (G − M) ÷ (100 − M), where M = 70 or 90.
  /// Returns 0 and flags ineligible if G < M.
  static double calculateGradesScore({
    required double gradePercent,
    required double minGradeM,
    double maxPoints = 35.0,
  }) {
    if (gradePercent < minGradeM) return 0.0;
    if (100.0 <= minGradeM) return maxPoints;
    final raw = maxPoints * (gradePercent - minGradeM) / (100.0 - minGradeM);
    return raw.clamp(0.0, maxPoints);
  }

  /// Each activity item scored out of 8: relevance (0..2), proof (0..2), depth (0..2), recency (0..2).
  /// Without proof => TOTAL IS ZERO (exact spec rule).
  /// Final = sum(top 4) / 32 * 15.
  static (double, List<ActivityScoreItem>) calculateActivitiesScore({
    required List<ActivityEntry> activities,
    required DateTime referenceDate,
    int topCount = 4,
    int maxPerItem = 8,
    double maxPoints = 15.0,
  }) {
    final items = <ActivityScoreItem>[];
    for (final act in activities) {
      final hasProof = act.attachmentPath.trim().isNotEmpty;
      if (!hasProof) {
        items.add(ActivityScoreItem(
          title: act.title.isEmpty ? 'نشاط بدون عنوان' : act.title,
          relevance: act.relatedToTargetMajor ? 2 : 0,
          proof: 0,
          depth: act.depthLevel.clamp(0, 2).toDouble(),
          recency: _recencyPoints(act.date, referenceDate),
          total: 0.0, // Without proof => 0!
        ));
        continue;
      }
      final relevance = act.relatedToTargetMajor ? 2.0 : 0.8;
      final proof = 2.0;
      double depth = act.depthLevel.clamp(0, 2).toDouble();
      if (act.hours >= 40 && depth < 2) depth = 2.0;
      final recency = _recencyPoints(act.date, referenceDate);
      final total = (relevance + proof + depth + recency).clamp(0.0, maxPerItem.toDouble());
      items.add(ActivityScoreItem(
        title: act.title.isEmpty ? 'نشاط' : act.title,
        relevance: relevance,
        proof: proof,
        depth: depth,
        recency: recency,
        total: total,
      ));
    }
    items.sort((a, b) => b.total.compareTo(a.total));
    final topSum = items.take(topCount).fold<double>(0.0, (s, e) => s + e.total);
    final denominator = topCount * maxPerItem;
    final score = denominator == 0 ? 0.0 : (topSum / denominator) * maxPoints;
    return (score.clamp(0.0, maxPoints), items);
  }

  static double _recencyPoints(String dateStr, DateTime ref) {
    final parsed = DateTime.tryParse(dateStr);
    if (parsed == null) return 1.0;
    final months = (ref.difference(parsed).inDays / 30.0).abs();
    if (months <= 18) return 2.0;
    if (months <= 36) return 1.0;
    return 0.0;
  }

  /// Coherence score: (compatible preferences / total preferences) × 15.
  static (double, int, int) calculatePreferenceCoherence({
    required List<String> preferenceProgramIds,
    required String targetMajorTrack,
    required AppConfigBundle config,
    double maxPoints = 15.0,
  }) {
    if (preferenceProgramIds.isEmpty) return (0.0, 0, 0);
    final compatSet = <String>{
      targetMajorTrack,
      ...(config.compatibilityGroups[targetMajorTrack] ?? const []),
    };
    var compatible = 0;
    for (final pid in preferenceProgramIds) {
      final p = config.programById(pid);
      if (p != null && compatSet.contains(p.track)) {
        compatible++;
      }
    }
    final score = (compatible / preferenceProgramIds.length) * maxPoints;
    return (score.clamp(0.0, maxPoints), compatible, preferenceProgramIds.length);
  }

  /// Separate Recommendation evaluation (/10):
  /// familiarity (3), examples (3), signature & contact (2), relevance (2).
  /// Returns the BEST single letter; score does NOT increase with number of letters!
  static RecommendationScoreResult? evaluateBestRecommendation(
    List<RecommendationLetter> letters,
  ) {
    if (letters.isEmpty) return null;
    RecommendationScoreResult? best;
    for (final l in letters) {
      final hasPages = l.pagePaths.isNotEmpty;
      final fam = l.knowsStudentWell ? (l.knownDuration.trim().isNotEmpty ? 3.0 : 2.0) : 1.0;
      final ex = l.hasConcreteExamples ? 3.0 : 1.0;
      final sig = (l.hasSignatureAndContact && l.contact.trim().isNotEmpty) ? 2.0 : 0.5;
      final rel = l.relevantToMajor ? 2.0 : 0.5;
      final factor = hasPages ? 1.0 : 0.4;
      final total = ((fam + ex + sig + rel) * factor).clamp(0.0, 10.0);
      final res = RecommendationScoreResult(
        letterId: l.id,
        authorName: l.authorName.trim().isEmpty ? 'مُوصٍ غير مسمى' : l.authorName.trim(),
        score: total,
        familiarity: fam * factor,
        examples: ex * factor,
        signatureContact: sig * factor,
        relevance: rel * factor,
      );
      if (best == null || res.score > best.score) {
        best = res;
      }
    }
    return best;
  }

  /// Local deterministic Letter of Intent rubric (/25) labeled "تقييم مبسط بدون AI".
  static LetterEvaluationResult evaluateLetterLocally(String text, {String majorLabel = ''}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return LetterEvaluationResult(
        total: 0,
        sourceLabelAr: AppConstants.localEvalLabelAr,
        sourceLabelEn: AppConstants.localEvalLabelEn,
        usedAi: false,
        criteria: const [
          LetterCriterionDetail(
            key: 'major',
            labelAr: 'دافع التخصص',
            labelEn: 'Major Motivation',
            score: 0,
            reasonAr: 'لم يُكتب خطاب النية بعد.',
            citedSentence: '',
            suggestionAr: 'اشرح لماذا اخترت هذا التخصص وما خلفيتك فيه.',
          ),
          LetterCriterionDetail(
            key: 'turkey',
            labelAr: 'لماذا تركيا',
            labelEn: 'Why Türkiye',
            score: 0,
            reasonAr: 'لا يوجد محتوى.',
            citedSentence: '',
            suggestionAr: 'اذكر أسباباً أكاديمية وموضوعية لاختيار تركيا.',
          ),
          LetterCriterionDetail(
            key: 'plan',
            labelAr: 'الخطة والأهداف',
            labelEn: 'Plan & Goals',
            score: 0,
            reasonAr: 'لا يوجد محتوى.',
            citedSentence: '',
            suggestionAr: 'أضف خطة واضحة لما بعد التخرج وإفادة بلدك.',
          ),
          LetterCriterionDetail(
            key: 'examples',
            labelAr: 'الأمثلة الملموسة',
            labelEn: 'Concrete Examples',
            score: 0,
            reasonAr: 'لا يوجد محتوى.',
            citedSentence: '',
            suggestionAr: 'ادعم كلامك بأرقام ومشاريع وتجارب فعلية.',
          ),
          LetterCriterionDetail(
            key: 'writing',
            labelAr: 'جودة الكتابة والتنظيم',
            labelEn: 'Writing & Structure',
            score: 0,
            reasonAr: 'لا يوجد محتوى.',
            citedSentence: '',
            suggestionAr: 'اكتب بين 1200 و2800 حرف في فقرات منظمة.',
          ),
        ],
      );
    }

    final sentences = trimmed
        .split(RegExp(r'[.!\n؟?]+'))
        .map((s) => s.trim())
        .where((s) => s.length >= 10)
        .toList();

    String findSentence(List<String> kws) {
      for (final s in sentences) {
        final lower = s.toLowerCase();
        if (kws.any((k) => lower.contains(k.toLowerCase()))) return s;
      }
      return '';
    }

    double scoreByKeywords(List<String> kws, {double base = 1.0}) {
      final lower = trimmed.toLowerCase();
      var hits = 0;
      for (final k in kws) {
        if (lower.contains(k.toLowerCase())) hits++;
      }
      if (hits == 0) return base;
      return min(5.0, base + hits * 1.15);
    }

    final majorKws = ['تخصص', 'هندسة', 'طب', 'حاسوب', 'برمجة', 'اقتصاد', 'قانون', 'خلفية', 'دراسة', 'major', 'engineering', 'medicine', 'study', if (majorLabel.isNotEmpty) majorLabel];
    final turkeyKws = ['تركيا', 'الجامعات التركية', 'أنقرة', 'إسطنبول', 'مختبرات', 'بحث', 'تركية', 'türkiye', 'turkey', 'istanbul', 'ankara', 'language'];
    final planKws = ['هدف', 'خطة', 'مستقبل', 'تخرج', 'بلدي', 'مجتمع', 'سنوات', 'تطوير', 'سأساهم', 'goal', 'plan', 'future', 'country', 'community', 'impact'];
    final exampleKws = ['مشروع', 'تطوع', 'مسابقة', 'جائزة', 'دورة', 'فريق', 'مبادرة', 'ساعة', 'نتيجة', 'بحث', 'project', 'volunteer', 'award', 'team', 'built', 'hours'];

    final sMajor = scoreByKeywords(majorKws, base: 1.0);
    final sTurkey = scoreByKeywords(turkeyKws, base: 0.8);
    final sPlan = scoreByKeywords(planKws, base: 0.8);
    final sExamples = scoreByKeywords(exampleKws, base: 0.6) + (RegExp(r'\d+').hasMatch(trimmed) ? 0.8 : 0.0);
    final sExClamped = sExamples.clamp(0.0, 5.0);

    final len = trimmed.length;
    final paragraphs = trimmed.split('\n').where((p) => p.trim().length > 30).length;
    double sWriting = 1.5;
    if (len >= 500) sWriting += 1.0;
    if (len >= 1200 && len <= 3000) sWriting += 1.5;
    if (paragraphs >= 3) sWriting += 1.0;
    if (len > 3000) sWriting -= 1.0;
    sWriting = sWriting.clamp(0.0, 5.0);

    final criteria = [
      LetterCriterionDetail(
        key: 'major',
        labelAr: 'دافع التخصص',
        labelEn: 'Major Motivation',
        score: sMajor,
        reasonAr: sMajor >= 3.5 ? 'يوضح ارتباطك بالتخصص المختار.' : 'يمكن ربط التخصص بخلفيتك بشكل أعمق.',
        citedSentence: findSentence(majorKws),
        suggestionAr: 'اشرح لحظة أو مشروعاً أطلق اهتمامك بهذا التخصص تحديداً.',
      ),
      LetterCriterionDetail(
        key: 'turkey',
        labelAr: 'لماذا تركيا',
        labelEn: 'Why Türkiye',
        score: sTurkey,
        reasonAr: sTurkey >= 3.5 ? 'يذكر أسباباً مرتبطة بالدراسة في تركيا.' : 'محتوى تركيا يحتاج مزيداً من التحديد.',
        citedSentence: findSentence(turkeyKws),
        suggestionAr: 'اذكر بيئة الجامعات التركية ومختبراتها أو موقعها العلمي دون عبارات عامة.',
      ),
      LetterCriterionDetail(
        key: 'plan',
        labelAr: 'الخطة والأهداف',
        labelEn: 'Plan & Goals',
        score: sPlan,
        reasonAr: sPlan >= 3.5 ? 'يظهر اتجاهاً مستقبلياً وخدمة للمجتمع.' : 'تحتاج خطة ما بعد التخرج إلى خطوات أوضح.',
        citedSentence: findSentence(planKws),
        suggestionAr: 'قسّم أهدافك إلى: أثناء الدراسة، وبعد التخرج بـ 3 و10 سنوات.',
      ),
      LetterCriterionDetail(
        key: 'examples',
        labelAr: 'الأمثلة الملموسة',
        labelEn: 'Concrete Examples',
        score: sExClamped,
        reasonAr: sExClamped >= 3.5 ? 'مدعوم بأمثلة أو إنجازات حقيقية.' : 'يفتقر إلى أمثلة مقاسة بأرقام ونتائج.',
        citedSentence: findSentence(exampleKws),
        suggestionAr: 'أضف أرقاماً حقيقية فقط (ساعات تطوع، عدد مستفيدين، نتيجة مشروع).',
      ),
      LetterCriterionDetail(
        key: 'writing',
        labelAr: 'جودة الكتابة والتنظيم',
        labelEn: 'Writing & Structure',
        score: sWriting,
        reasonAr: 'عدد الأحرف: $len / 3000، الفقرات: $paragraphs.',
        citedSentence: sentences.isNotEmpty ? sentences.first : '',
        suggestionAr: len < 1200
            ? 'حاول الوصول إلى 1200–2800 حرف لإعطاء صورة وافية.'
            : 'تأكد من مراجعة الإملاء والربط السلس بين الفقرات.',
      ),
    ];

    final total = criteria.fold<double>(0.0, (s, c) => s + c.score).clamp(0.0, 25.0);
    return LetterEvaluationResult(
      total: total,
      sourceLabelAr: AppConstants.localEvalLabelAr,
      sourceLabelEn: AppConstants.localEvalLabelEn,
      usedAi: false,
      criteria: criteria,
    );
  }

  static double calculateGoalClarity({
    required ApplicationDraft draft,
    required double coherenceScore,
    required LetterEvaluationResult letter,
    double maxPoints = 10.0,
  }) {
    final planScore = letter.criteria
        .firstWhere((c) => c.key == 'plan', orElse: () => letter.criteria.first)
        .score; // 0..5
    final coherenceRatio = (coherenceScore / 15.0).clamp(0.0, 1.0);
    final hasNotes = draft.letterNotes.trim().length >= 20 ? 1.0 : 0.0;
    final hasTargetMajor = draft.targetMajorTrack.isNotEmpty ? 1.0 : 0.0;
    final score = (planScore * 1.1) + (coherenceRatio * 2.5) + hasNotes + hasTargetMajor;
    return score.clamp(0.0, maxPoints);
  }

  static FileScoreBreakdown evaluateFile({
    required ApplicationDraft draft,
    required AppConfigBundle config,
    LetterEvaluationResult? letterOverride,
  }) {
    final isHealth = config.eligibility.healthScienceMajors.contains(draft.targetMajorTrack);
    final minGradeM = isHealth
        ? config.eligibility.minGradeHealthSciences
        : config.eligibility.minGradeGeneral;
    final g = draft.computeGradePercent();
    final isBelow = g < minGradeM;

    final gradesScore = calculateGradesScore(
      gradePercent: g,
      minGradeM: minGradeM,
      maxPoints: config.weights.gradesWeight,
    );

    final (actScore, actDetails) = calculateActivitiesScore(
      activities: draft.activities,
      referenceDate: config.eligibility.referenceDate,
      topCount: config.weights.activitiesTopCount,
      maxPerItem: config.weights.activitiesMaxPerItem,
      maxPoints: config.weights.activitiesWeight,
    );

    final letterEval = letterOverride ??
        evaluateLetterLocally(
          draft.letterOfIntent,
          majorLabel: config.trackLabel(draft.targetMajorTrack, true),
        );

    final (cohScore, compatCount, totalCount) = calculatePreferenceCoherence(
      preferenceProgramIds: draft.preferenceProgramIds,
      targetMajorTrack: draft.targetMajorTrack,
      config: config,
      maxPoints: config.weights.coherenceWeight,
    );

    final goalScore = calculateGoalClarity(
      draft: draft,
      coherenceScore: cohScore,
      letter: letterEval,
      maxPoints: config.weights.goalsWeight,
    );

    final total = (gradesScore + actScore + letterEval.total + cohScore + goalScore).clamp(0.0, 100.0);
    final bestRec = evaluateBestRecommendation(draft.recommendations);

    return FileScoreBreakdown(
      gradesScore: gradesScore,
      activitiesScore: actScore,
      letterScore: letterEval.total,
      coherenceScore: cohScore,
      goalClarityScore: goalScore,
      totalFileScore: total,
      isBelowMinGrade: isBelow,
      requiredMinGrade: minGradeM,
      activityDetails: actDetails,
      letterEvaluation: letterEval,
      bestRecommendation: bestRec,
      compatiblePreferencesCount: compatCount,
      totalPreferencesCount: totalCount,
    );
  }

  /// Final weighted score: 40% file + 30% exam + 30% interview.
  static double calculateFinalScore({
    required double fileScore,
    required double examScore,
    required double interviewScore,
    required ScoringWeightsConfig weights,
  }) {
    return (fileScore * weights.finalFileWeight +
            examScore * weights.finalExamWeight +
            interviewScore * weights.finalInterviewWeight)
        .clamp(0.0, 100.0);
  }
}
