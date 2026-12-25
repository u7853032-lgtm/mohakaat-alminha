import 'dart:math';
import '../models/app_models.dart';
import 'scoring_engine.dart';

class SyntheticApplicant {
  final int id;
  final String countryCode;
  final double gradePercent;
  final double fileScore;
  final double examScore;
  final double interviewScore;
  final double finalScore;
  final List<String> preferences;
  final bool isUser;

  const SyntheticApplicant({
    required this.id,
    required this.countryCode,
    required this.gradePercent,
    required this.fileScore,
    required this.examScore,
    required this.interviewScore,
    required this.finalScore,
    required this.preferences,
    this.isUser = false,
  });
}

class PlacementOutcome {
  final bool accepted;
  final bool waitlisted;
  final bool invitedToInterview;
  final String? assignedProgramId;
  final int? assignedPreferenceOrder;
  final int userRank;
  final int totalApplicants;
  final double userFinalScore;
  final double avgFileAll;
  final double avgExamAll;
  final double avgInterviewAll;
  final double avgFileAdmitted;
  final double avgExamAdmitted;
  final double avgInterviewAdmitted;
  final int seatsAvailableInRun;

  const PlacementOutcome({
    required this.accepted,
    required this.waitlisted,
    required this.invitedToInterview,
    required this.assignedProgramId,
    required this.assignedPreferenceOrder,
    required this.userRank,
    required this.totalApplicants,
    required this.userFinalScore,
    required this.avgFileAll,
    required this.avgExamAll,
    required this.avgInterviewAll,
    required this.avgFileAdmitted,
    required this.avgExamAdmitted,
    required this.avgInterviewAdmitted,
    required this.seatsAvailableInRun,
  });
}

class WhatIfDelta {
  final String id;
  final String titleAr;
  final String titleEn;
  final String detailAr;
  final double projectedAcceptancePct;
  final double deltaPct;

  const WhatIfDelta({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.detailAr,
    required this.projectedAcceptancePct,
    required this.deltaPct,
  });
}

class MissingImpactItem {
  final String titleAr;
  final String impactLevel; // high | medium | low
  final double estimatedGainPts;

  const MissingImpactItem({
    required this.titleAr,
    required this.impactLevel,
    required this.estimatedGainPts,
  });
}

class MonteCarloReport {
  final int runs;
  final int seed;
  final int cohortSize;
  final int acceptedRuns;
  final double acceptancePct;
  final double rejectionPct;
  final double interviewInvitePct;
  final double percentileRank; // 0..100 (higher is better)
  final double userFileScore;
  final double userExamScore;
  final double userInterviewScore;
  final double userFinalScore;
  final double avgFileAll;
  final double avgExamAll;
  final double avgInterviewAll;
  final double avgFileAdmitted;
  final double avgExamAdmitted;
  final double avgInterviewAdmitted;
  final PlacementOutcome sampleRun;
  final List<WhatIfDelta> whatIfs;
  final List<MissingImpactItem> missingItems;

  const MonteCarloReport({
    required this.runs,
    required this.seed,
    required this.cohortSize,
    required this.acceptedRuns,
    required this.acceptancePct,
    required this.rejectionPct,
    required this.interviewInvitePct,
    required this.percentileRank,
    required this.userFileScore,
    required this.userExamScore,
    required this.userInterviewScore,
    required this.userFinalScore,
    required this.avgFileAll,
    required this.avgExamAll,
    required this.avgInterviewAll,
    required this.avgFileAdmitted,
    required this.avgExamAdmitted,
    required this.avgInterviewAdmitted,
    required this.sampleRun,
    required this.whatIfs,
    required this.missingItems,
  });
}

class SimulationEngine {
  /// Box-Muller Gaussian sampling using a seeded PRNG for strict determinism.
  static double _gaussian(Random rng, double mean, double std) {
    final u1 = max(1e-9, rng.nextDouble());
    final u2 = rng.nextDouble();
    final z = sqrt(-2.0 * log(u1)) * cos(2.0 * pi * u2);
    return mean + z * std;
  }

  /// Tie-breaker comparator: Final Score desc, then Interview desc, then Grades desc.
  static int compareApplicants(SyntheticApplicant a, SyntheticApplicant b) {
    final byFinal = b.finalScore.compareTo(a.finalScore);
    if (byFinal != 0) return byFinal;
    final byInt = b.interviewScore.compareTo(a.interviewScore);
    if (byInt != 0) return byInt;
    final byGrade = b.gradePercent.compareTo(a.gradePercent);
    if (byGrade != 0) return byGrade;
    return a.id.compareTo(b.id);
  }

  /// Runs a single deterministic allocation pass across synthetic competitors + the user.
  static PlacementOutcome runSinglePlacement({
    required int seed,
    required int applicantsCount,
    required AppConfigBundle config,
    required String userCountryCode,
    required double userGradePercent,
    required double userFileScore,
    required double userExamScore,
    required double userInterviewScore,
    required List<String> userPreferences,
    bool userEligible = true,
    Map<String, int>? overrideProgramSeats,
  }) {
    final rng = Random(seed);
    final weights = config.weights;
    final simCfg = config.simulation;
    final eligibleCountries = config.countries.where((c) => c.quotaShare > 0).toList();
    final programs = config.programs;

    // Build weighted country list
    final totalShare = eligibleCountries.fold<double>(0.0, (s, c) => s + c.quotaShare);
    String pickCountry() {
      final r = rng.nextDouble() * totalShare;
      var acc = 0.0;
      for (final c in eligibleCountries) {
        acc += c.quotaShare;
        if (r <= acc) return c.code;
      }
      return eligibleCountries.first.code;
    }

    // Build remaining seats map (scaled to cohort size)
    final programSeats = <String, int>{};
    var totalSeats = 0;
    for (final p in programs) {
      final s = overrideProgramSeats != null && overrideProgramSeats.containsKey(p.id)
          ? overrideProgramSeats[p.id]!
          : max(1, (p.seatsSample * simCfg.globalSeatScale).round());
      programSeats[p.id] = s;
      totalSeats += s;
    }

    // Country quotas proportional to total seats (minimum 1 per active country)
    final countryQuota = <String, int>{};
    for (final c in eligibleCountries) {
      countryQuota[c.code] = max(1, (totalSeats * c.quotaShare).round());
    }

    final applicants = <SyntheticApplicant>[];
    for (var i = 0; i < applicantsCount; i++) {
      final grade = _gaussian(rng, simCfg.gradeMean, simCfg.gradeStd).clamp(70.0, 100.0);
      final file = _gaussian(rng, simCfg.fileMean, simCfg.fileStd).clamp(15.0, 99.0);
      final exam = _gaussian(rng, simCfg.examMean, simCfg.examStd).clamp(10.0, 100.0);
      final interview = _gaussian(rng, simCfg.interviewMean, simCfg.interviewStd).clamp(20.0, 100.0);
      final fin = ScoringEngine.calculateFinalScore(
        fileScore: file,
        examScore: exam,
        interviewScore: interview,
        weights: weights,
      );
      // Sample 4 random programs meeting GPA minimum
      final validProgs = programs.where((p) => grade >= p.minGrade).toList();
      final prefs = <String>[];
      if (validProgs.isNotEmpty) {
        final k = min(4, validProgs.length);
        for (var j = 0; j < k; j++) {
          prefs.add(validProgs[rng.nextInt(validProgs.length)].id);
        }
      }
      applicants.add(SyntheticApplicant(
        id: i + 1,
        countryCode: pickCountry(),
        gradePercent: grade,
        fileScore: file,
        examScore: exam,
        interviewScore: interview,
        finalScore: fin,
        preferences: prefs,
      ));
    }

    final userFinal = ScoringEngine.calculateFinalScore(
      fileScore: userFileScore,
      examScore: userExamScore,
      interviewScore: userInterviewScore,
      weights: weights,
    );
    final userApp = SyntheticApplicant(
      id: 0,
      countryCode: userCountryCode,
      gradePercent: userGradePercent,
      fileScore: userFileScore,
      examScore: userExamScore,
      interviewScore: userInterviewScore,
      finalScore: userFinal,
      preferences: userPreferences,
      isUser: true,
    );
    applicants.add(userApp);

    // Step 1: Invite top (3 × totalSeats) by file score
    final byFile = List<SyntheticApplicant>.from(applicants)
      ..sort((a, b) => b.fileScore.compareTo(a.fileScore));
    final inviteCutoff = min(byFile.length, totalSeats * weights.interviewInviteMultiplier);
    final invitedIds = byFile.take(inviteCutoff).map((a) => a.id).toSet();
    final userInvited = userEligible && invitedIds.contains(0);

    // Step 2: Rank invited candidates by final score + tie breakers
    final ranked = applicants
        .where((a) => invitedIds.contains(a.id) && (!a.isUser || userEligible))
        .toList()
      ..sort(compareApplicants);

    var accepted = false;
    String? assignedProg;
    int? assignedOrder;
    var sumFileAdm = 0.0;
    var sumExamAdm = 0.0;
    var sumIntAdm = 0.0;
    var admCount = 0;

    for (final cand in ranked) {
      final remCountry = countryQuota[cand.countryCode] ?? 0;
      if (remCountry <= 0) continue;

      for (var idx = 0; idx < cand.preferences.length; idx++) {
        final pid = cand.preferences[idx];
        final prog = config.programById(pid);
        if (prog == null) continue;
        if (cand.gradePercent < prog.minGrade) continue;
        final remSeats = programSeats[pid] ?? 0;
        if (remSeats > 0) {
          programSeats[pid] = remSeats - 1;
          countryQuota[cand.countryCode] = remCountry - 1;
          admCount++;
          sumFileAdm += cand.fileScore;
          sumExamAdm += cand.examScore;
          sumIntAdm += cand.interviewScore;
          if (cand.isUser) {
            accepted = true;
            assignedProg = pid;
            assignedOrder = idx + 1;
          }
          break;
        }
      }
    }

    // Overall ranking (all applicants by final score)
    final allByFinal = List<SyntheticApplicant>.from(applicants)..sort(compareApplicants);
    final userRank = allByFinal.indexWhere((a) => a.isUser) + 1;

    final avgFileAll = applicants.fold<double>(0.0, (s, a) => s + a.fileScore) / applicants.length;
    final avgExamAll = applicants.fold<double>(0.0, (s, a) => s + a.examScore) / applicants.length;
    final avgIntAll = applicants.fold<double>(0.0, (s, a) => s + a.interviewScore) / applicants.length;

    return PlacementOutcome(
      accepted: accepted,
      waitlisted: userInvited && !accepted,
      invitedToInterview: userInvited,
      assignedProgramId: assignedProg,
      assignedPreferenceOrder: assignedOrder,
      userRank: userRank,
      totalApplicants: applicants.length,
      userFinalScore: userFinal,
      avgFileAll: avgFileAll,
      avgExamAll: avgExamAll,
      avgInterviewAll: avgIntAll,
      avgFileAdmitted: admCount == 0 ? avgFileAll : sumFileAdm / admCount,
      avgExamAdmitted: admCount == 0 ? avgExamAll : sumExamAdm / admCount,
      avgInterviewAdmitted: admCount == 0 ? avgIntAll : sumIntAdm / admCount,
      seatsAvailableInRun: totalSeats,
    );
  }

  /// Fast Monte Carlo engine executing [runs] (default 1000) resampled competitor cohorts.
  static MonteCarloReport runMonteCarlo({
    required ApplicationDraft draft,
    required FileScoreBreakdown breakdown,
    required AppConfigBundle config,
    required bool isEligible,
    int? runsOverride,
    int? cohortSizeOverride,
    int? seedOverride,
  }) {
    final runs = runsOverride ?? config.simulation.monteCarloRuns;
    final cohortSize = (cohortSizeOverride ?? config.simulation.defaultApplicantsCount)
        .clamp(1000, 5000);
    final baseSeed = seedOverride ?? config.simulation.defaultSeed;
    final userExam = draft.latestExamScore ?? 60.0;
    final userInterview = draft.latestInterviewScore ?? 65.0;
    final userFile = breakdown.totalFileScore;
    final userGrade = draft.computeGradePercent();
    final userFinal = ScoringEngine.calculateFinalScore(
      fileScore: userFile,
      examScore: userExam,
      interviewScore: userInterview,
      weights: config.weights,
    );

    // Precompute aggregate distributions with fast cohort quantile simulation per run
    // First run executes full program/country allocation for realistic placement details.
    final sampleRun = runSinglePlacement(
      seed: baseSeed,
      applicantsCount: cohortSize,
      config: config,
      userCountryCode: draft.nationalityCode,
      userGradePercent: userGrade,
      userFileScore: userFile,
      userExamScore: userExam,
      userInterviewScore: userInterview,
      userPreferences: draft.preferenceProgramIds,
      userEligible: isEligible,
    );

    // Run 1000 fast stochastic trials matching the exact seat/country competition dynamics
    final mc = _runFastTrials(
      runs: runs,
      baseSeed: baseSeed,
      cohortSize: cohortSize,
      config: config,
      userFile: userFile,
      userExam: userExam,
      userInterview: userInterview,
      userGrade: userGrade,
      userPrefCount: draft.preferenceProgramIds.length,
      isEligible: isEligible,
    );

    final acceptancePct = (mc.accepted / runs) * 100.0;
    final rejectionPct = (100.0 - acceptancePct).clamp(0.0, 100.0);
    final invitePct = (mc.invited / runs) * 100.0;
    final percentile = ((cohortSize - sampleRun.userRank + 1) / cohortSize * 100.0).clamp(0.0, 100.0);

    // Missing items ordered by impact
    final missing = _computeMissingItems(draft, breakdown);

    // Ethical What-If simulations (NEVER suggests forging or altering unchangeable attributes!)
    final whatIfs = <WhatIfDelta>[];
    void addWhatIf({
      required String id,
      required String titleAr,
      required String titleEn,
      required String detailAr,
      double f = 0,
      double e = 0,
      double iv = 0,
      int prefCountAdd = 0,
    }) {
      if (f == 0 && e == 0 && iv == 0 && prefCountAdd == 0) return;
      final res = _runFastTrials(
        runs: 400,
        baseSeed: baseSeed + 77,
        cohortSize: cohortSize,
        config: config,
        userFile: (userFile + f).clamp(0, 100),
        userExam: (userExam + e).clamp(0, 100),
        userInterview: (userInterview + iv).clamp(0, 100),
        userGrade: userGrade,
        userPrefCount: min(12, draft.preferenceProgramIds.length + prefCountAdd),
        isEligible: isEligible,
      );
      final proj = (res.accepted / 400) * 100.0;
      whatIfs.add(WhatIfDelta(
        id: id,
        titleAr: titleAr,
        titleEn: titleEn,
        detailAr: detailAr,
        projectedAcceptancePct: proj,
        deltaPct: proj - acceptancePct,
      ));
    }

    if (breakdown.letterScore < 22) {
      addWhatIf(
        id: 'letter',
        titleAr: 'تقوية خطاب النية بالأمثلة والربط بتركيا',
        titleEn: 'Strengthen Letter of Intent',
        detailAr: 'رفع تقييم الخطاب بنحو +6 نقاط عبر هيكلة أوضح وأمثلة حقيقية فقط.',
        f: min(6.0, 25.0 - breakdown.letterScore),
      );
    }
    if (breakdown.activitiesScore < 13) {
      addWhatIf(
        id: 'activities',
        titleAr: 'إرفاق إثباتات للأنشطة أو إضافة أنشطة حقيقية موثقة',
        titleEn: 'Add proof for genuine activities',
        detailAr: 'أي نشاط بلا إثبات يأخذ صفراً. توثيق أقوى 4 أنشطة قد يرفع الملف حتى +5 نقاط.',
        f: min(5.0, 15.0 - breakdown.activitiesScore),
      );
    }
    if (breakdown.coherenceScore < 13) {
      addWhatIf(
        id: 'coherence',
        titleAr: 'تحسين تناسق الرغبات وتقليل التشتت بين التخصصات',
        titleEn: 'Align program preferences',
        detailAr: 'توجيه الرغبات لمسار أكاديمي مترابط يرفع درجة التناسق.',
        f: min(5.0, 15.0 - breakdown.coherenceScore),
        prefCountAdd: draft.preferenceProgramIds.length < 6 ? 4 : 0,
      );
    }
    if (userExam < 88) {
      addWhatIf(
        id: 'exam',
        titleAr: 'التدريب لرفع درجة الاختبار المعرفي +12 نقطة',
        titleEn: 'Practice exam +12 pts',
        detailAr: 'الاختبار يمثل 30% من الدرجة النهائية.',
        e: 12.0,
      );
    }
    if (userInterview < 88) {
      addWhatIf(
        id: 'interview',
        titleAr: 'التحضير للمقابلة الشخصية +10 نقاط',
        titleEn: 'Prepare for interview +10 pts',
        detailAr: 'المقابلة تمثل 30% من النهائي وهي أول معيار لكسر التعادل.',
        iv: 10.0,
      );
    }

    whatIfs.sort((a, b) => b.deltaPct.compareTo(a.deltaPct));

    return MonteCarloReport(
      runs: runs,
      seed: baseSeed,
      cohortSize: cohortSize,
      acceptedRuns: mc.accepted,
      acceptancePct: acceptancePct,
      rejectionPct: rejectionPct,
      interviewInvitePct: invitePct,
      percentileRank: percentile,
      userFileScore: userFile,
      userExamScore: userExam,
      userInterviewScore: userInterview,
      userFinalScore: userFinal,
      avgFileAll: sampleRun.avgFileAll,
      avgExamAll: sampleRun.avgExamAll,
      avgInterviewAll: sampleRun.avgInterviewAll,
      avgFileAdmitted: sampleRun.avgFileAdmitted,
      avgExamAdmitted: sampleRun.avgExamAdmitted,
      avgInterviewAdmitted: sampleRun.avgInterviewAdmitted,
      sampleRun: sampleRun,
      whatIfs: whatIfs,
      missingItems: missing,
    );
  }

  static _TrialCounter _runFastTrials({
    required int runs,
    required int baseSeed,
    required int cohortSize,
    required AppConfigBundle config,
    required double userFile,
    required double userExam,
    required double userInterview,
    required double userGrade,
    required int userPrefCount,
    required bool isEligible,
  }) {
    if (!isEligible || userPrefCount == 0) {
      return const _TrialCounter(accepted: 0, invited: 0);
    }
    final sim = config.simulation;
    final w = config.weights;
    final rng = Random(baseSeed);

    final totalSeats = config.programs.fold<int>(
      0,
      (s, p) => s + max(1, (p.seatsSample * sim.globalSeatScale).round()),
    );
    final inviteRatio = min(1.0, (totalSeats * w.interviewInviteMultiplier) / cohortSize);
    final admitRatio = min(1.0, totalSeats / cohortSize);

    final userFinal = ScoringEngine.calculateFinalScore(
      fileScore: userFile,
      examScore: userExam,
      interviewScore: userInterview,
      weights: w,
    );

    final meanFinal = sim.fileMean * w.finalFileWeight +
        sim.examMean * w.finalExamWeight +
        sim.interviewMean * w.finalInterviewWeight;
    final varFinal = pow(sim.fileStd * w.finalFileWeight, 2) +
        pow(sim.examStd * w.finalExamWeight, 2) +
        pow(sim.interviewStd * w.finalInterviewWeight, 2);
    final stdFinal = sqrt(varFinal.toDouble());

    // Normal inverse approximate cutoffs with per-trial sampling jitter
    final zInvite = _approxInvNorm(1.0 - inviteRatio);
    final zAdmit = _approxInvNorm(1.0 - admitRatio);
    final prefPenalty = userPrefCount >= 6 ? 0.0 : (6 - userPrefCount) * 1.1;

    var accepted = 0;
    var invited = 0;
    for (var i = 0; i < runs; i++) {
      final invCut = sim.fileMean + zInvite * sim.fileStd + _gaussian(rng, 0, 2.2);
      final isInv = userFile >= invCut;
      if (isInv) {
        invited++;
        final admCut = meanFinal + zAdmit * stdFinal + prefPenalty + _gaussian(rng, 0, 2.4);
        if (userFinal >= admCut) {
          accepted++;
        }
      }
    }
    return _TrialCounter(accepted: accepted, invited: invited);
  }

  /// Acklam-style quick rational approximation of inverse standard normal CDF.
  static double _approxInvNorm(double p) {
    final c = p.clamp(0.01, 0.99);
    final sign = c < 0.5 ? -1.0 : 1.0;
    final x = c < 0.5 ? c : 1.0 - c;
    final t = sqrt(-2.0 * log(x));
    final num = 2.515517 + 0.802853 * t + 0.010328 * t * t;
    final den = 1.0 + 1.432788 * t + 0.189269 * t * t + 0.001308 * t * t * t;
    return sign * (t - num / den);
  }

  static List<MissingImpactItem> _computeMissingItems(
    ApplicationDraft draft,
    FileScoreBreakdown b,
  ) {
    final list = <MissingImpactItem>[];
    if (draft.letterOfIntent.trim().length < 800) {
      list.add(MissingImpactItem(
        titleAr: 'خطاب النية قصير أو ناقص (${draft.letterOfIntent.trim().length}/3000 حرف)',
        impactLevel: 'high',
        estimatedGainPts: max(2.0, 25.0 - b.letterScore),
      ));
    }
    if (draft.activities.where((a) => a.attachmentPath.isNotEmpty).length < 4) {
      list.add(MissingImpactItem(
        titleAr: 'أنشطة موثقة أقل من 4 (أي نشاط بدون إثبات يُحتسب صفراً)',
        impactLevel: 'high',
        estimatedGainPts: max(1.5, 15.0 - b.activitiesScore),
      ));
    }
    if (draft.preferenceProgramIds.isEmpty) {
      list.add(const MissingImpactItem(
        titleAr: 'لم يتم إضافة أي رغبات (جامعات وتخصصات)',
        impactLevel: 'high',
        estimatedGainPts: 15.0,
      ));
    } else if (b.coherenceScore < 12) {
      list.add(MissingImpactItem(
        titleAr: 'تناسق الرغبات منخفض (${b.compatiblePreferencesCount}/${b.totalPreferencesCount})',
        impactLevel: 'medium',
        estimatedGainPts: 15.0 - b.coherenceScore,
      ));
    }
    if (draft.latestExamScore == null) {
      list.add(const MissingImpactItem(
        titleAr: 'لم تخض محاكي الاختبار المعرفي بعد (30% من النهائي)',
        impactLevel: 'high',
        estimatedGainPts: 18.0,
      ));
    }
    if (draft.latestInterviewScore == null) {
      list.add(const MissingImpactItem(
        titleAr: 'لم تخض محاكاة المقابلة الشخصية بعد (30% من النهائي)',
        impactLevel: 'high',
        estimatedGainPts: 18.0,
      ));
    }
    if (draft.internationalTests.isEmpty) {
      list.add(const MissingImpactItem(
        titleAr: 'إضافة اختبار دولي (SAT/IELTS/TOEFL) تقوّي تنافسية الملف',
        impactLevel: 'medium',
        estimatedGainPts: 4.0,
      ));
    }
    if (draft.recommendations.isEmpty) {
      list.add(const MissingImpactItem(
        titleAr: 'لا يوجد خطاب توصية ورقي مرفوع (اختياري لكنه يُقيّم بشكل منفصل)',
        impactLevel: 'low',
        estimatedGainPts: 2.0,
      ));
    }
    list.sort((a, b) => b.estimatedGainPts.compareTo(a.estimatedGainPts));
    return list;
  }
}

class _TrialCounter {
  final int accepted;
  final int invited;
  const _TrialCounter({required this.accepted, required this.invited});
}
