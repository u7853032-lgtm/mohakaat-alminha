import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants.dart';
import '../data/config_loader.dart';
import '../data/database.dart';
import '../models/app_models.dart';
import '../services/ai_proxy_service.dart';
import '../services/eligibility_engine.dart';
import '../services/scoring_engine.dart';
import '../services/simulation_engine.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  db.probeCipherStatus();
  ref.onDispose(() => db.close());
  return db;
});

final configVersionTickProvider = StateProvider<int>((ref) => 0);

final configProvider = FutureProvider<AppConfigBundle>((ref) async {
  ref.watch(configVersionTickProvider);
  final db = ref.watch(databaseProvider);
  return ConfigLoader.loadAll(db: db);
});

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.light);
final localeProvider = StateProvider<Locale>((ref) => const Locale('ar'));

class AuthState {
  final bool initialized;
  final bool hasAccount;
  final bool isLoggedIn;
  final String username;

  const AuthState({
    this.initialized = false,
    this.hasAccount = false,
    this.isLoggedIn = false,
    this.username = '',
  });

  AuthState copyWith({
    bool? initialized,
    bool? hasAccount,
    bool? isLoggedIn,
    String? username,
  }) =>
      AuthState(
        initialized: initialized ?? this.initialized,
        hasAccount: hasAccount ?? this.hasAccount,
        isLoggedIn: isLoggedIn ?? this.isLoggedIn,
        username: username ?? this.username,
      );
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AppDatabase db;
  AuthNotifier(this.db) : super(const AuthState()) {
    refresh();
  }

  Future<void> refresh() async {
    final acc = await db.getFirstAccount();
    state = state.copyWith(
      initialized: true,
      hasAccount: acc != null,
      username: acc?.username ?? '',
    );
  }

  void loginSuccess(String username) {
    state = state.copyWith(
      initialized: true,
      hasAccount: true,
      isLoggedIn: true,
      username: username,
    );
  }

  void logout() {
    state = state.copyWith(isLoggedIn: false);
  }

  void resetAll() {
    state = const AuthState(initialized: true, hasAccount: false, isLoggedIn: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(databaseProvider));
});

final aiSettingsProvider = StateProvider<AiProxySettings>((ref) => const AiProxySettings());

final lastSavedProvider = StateProvider<DateTime?>((ref) => null);

class DraftNotifier extends StateNotifier<ApplicationDraft> {
  final AppDatabase db;
  final Ref ref;
  Timer? _saveTimer;

  DraftNotifier(this.db, this.ref) : super(ApplicationDraft()) {
    load();
  }

  Future<void> load() async {
    final raw = await db.loadDraftJson('active_draft');
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        state = ApplicationDraft.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        // Keep clean draft if corrupted
      }
    }
  }

  void update(void Function(ApplicationDraft d) mutate, {bool immediate = false}) {
    final next = state.copy();
    mutate(next);
    next.gradePercent = next.computeGradePercent();
    next.updatedAt = DateTime.now();
    state = next;
    _scheduleSave(immediate: immediate);
  }

  void replace(ApplicationDraft draft) {
    draft.gradePercent = draft.computeGradePercent();
    draft.updatedAt = DateTime.now();
    state = draft;
    _scheduleSave(immediate: true);
  }

  void _scheduleSave({bool immediate = false}) {
    _saveTimer?.cancel();
    if (immediate) {
      _persistNow();
    } else {
      _saveTimer = Timer(const Duration(milliseconds: 350), _persistNow);
    }
  }

  Future<void> _persistNow() async {
    await db.saveDraftJson('active_draft', jsonEncode(state.toJson()));
    ref.read(lastSavedProvider.notifier).state = DateTime.now();
  }

  Future<void> flush() async {
    _saveTimer?.cancel();
    await _persistNow();
  }

  void resetEmpty() {
    _saveTimer?.cancel();
    state = ApplicationDraft();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }
}

final draftProvider = StateNotifierProvider<DraftNotifier, ApplicationDraft>((ref) {
  return DraftNotifier(ref.watch(databaseProvider), ref);
});

final letterEvaluationOverrideProvider = StateProvider<LetterEvaluationResult?>((ref) => null);

final eligibilityProvider = Provider<EligibilityResult?>((ref) {
  final cfg = ref.watch(configProvider).valueOrNull;
  if (cfg == null) return null;
  final d = ref.watch(draftProvider);
  final hasEnroll = d.enrollmentProofPath.isNotEmpty || d.documents.any((x) => x.slot == 'enrollment');
  final hasTrans = d.transcriptPath.isNotEmpty || d.documents.any((x) => x.slot == 'transcript');
  return EligibilityEngine.evaluate(
    rules: cfg.eligibility,
    nationalityCode: d.nationalityCode,
    isFormerTurkishCitizen: d.isFormerTurkishCitizen,
    birthDate: DateTime.tryParse(d.birthDate),
    gradePercent: d.computeGradePercent(),
    targetMajorTrack: d.targetMajorTrack,
    enrolledInTurkishUniSameLevel: d.currentlyEnrolledTurkishUniSameLevel,
    isGraduated: d.isGraduated,
    expectedGraduationDate: DateTime.tryParse(d.eduEndDate),
    hasEnrollmentProof: hasEnroll,
    hasCurrentTranscript: hasTrans,
    secondNationalityCode: d.secondNationalityCode,
  );
});

final fileScoreProvider = Provider<FileScoreBreakdown?>((ref) {
  final cfg = ref.watch(configProvider).valueOrNull;
  if (cfg == null) return null;
  final d = ref.watch(draftProvider);
  final ov = ref.watch(letterEvaluationOverrideProvider);
  return ScoringEngine.evaluateFile(
    draft: d,
    config: cfg,
    letterOverride: ov,
  );
});

final sectionStatusesProvider = Provider<Map<String, SectionStatus>>((ref) {
  final d = ref.watch(draftProvider);
  final elig = ref.watch(eligibilityProvider);

  SectionStatus docStatus() {
    if (d.documents.any((x) => x.ocrStatus == 'mismatch' || x.ocrStatus == 'invalid' || x.ocrStatus == 'needs_review')) {
      return SectionStatus.needsReview;
    }
    final hasId = d.documents.any((x) => x.slot == 'id_doc') || d.idAttachmentPath.isNotEmpty;
    final hasDipOrEnroll = d.isGraduated
        ? (d.documents.any((x) => x.slot == 'diploma') || d.diplomaPath.isNotEmpty)
        : (d.documents.any((x) => x.slot == 'enrollment') || d.enrollmentProofPath.isNotEmpty);
    final hasTrans = d.documents.any((x) => x.slot == 'transcript') || d.transcriptPath.isNotEmpty;
    if (hasId && hasDipOrEnroll && hasTrans) return SectionStatus.complete;
    return SectionStatus.missingRequired;
  }

  return {
    AppConstants.secPersonal: (d.firstName.trim().isNotEmpty && d.lastName.trim().isNotEmpty && d.birthDate.isNotEmpty && d.nationalityCode.isNotEmpty)
        ? SectionStatus.complete
        : SectionStatus.missingRequired,
    AppConstants.secFamily: (d.motherFirstName.trim().isNotEmpty && d.fatherFirstName.trim().isNotEmpty)
        ? SectionStatus.complete
        : SectionStatus.missingRequired,
    AppConstants.secContact: (d.contactCity.trim().isNotEmpty && d.mobile.trim().isNotEmpty)
        ? SectionStatus.complete
        : SectionStatus.missingRequired,
    AppConstants.secEducation: (d.schoolName.trim().isEmpty || d.gradePercent <= 0)
        ? SectionStatus.missingRequired
        : (!d.isGraduated && (elig?.status == EligibilityStatus.humanReview || elig?.status == EligibilityStatus.conditional)
            ? SectionStatus.needsReview
            : SectionStatus.complete),
    AppConstants.secLanguages: d.nativeLanguage.trim().isNotEmpty
        ? SectionStatus.complete
        : SectionStatus.missingRequired,
    AppConstants.secExperience: d.experiences.isNotEmpty ? SectionStatus.complete : SectionStatus.optionalEmpty,
    AppConstants.secTests: d.internationalTests.isNotEmpty ? SectionStatus.complete : SectionStatus.optionalEmpty,
    AppConstants.secActivities: d.activities.isEmpty
        ? SectionStatus.optionalEmpty
        : (d.activities.any((a) => a.attachmentPath.isEmpty) ? SectionStatus.needsReview : SectionStatus.complete),
    AppConstants.secTurkey: d.howHeardAboutScholarship.trim().isNotEmpty ? SectionStatus.complete : SectionStatus.optionalEmpty,
    AppConstants.secTerms: d.termsAccepted ? SectionStatus.complete : SectionStatus.missingRequired,
    AppConstants.secPreferences: d.preferenceProgramIds.isNotEmpty
        ? SectionStatus.complete
        : SectionStatus.missingRequired,
    AppConstants.secLetter: d.letterOfIntent.trim().isEmpty
        ? SectionStatus.missingRequired
        : (d.letterOfIntent.trim().length > 3000 || d.letterOfIntent.trim().length < 250
            ? SectionStatus.needsReview
            : SectionStatus.complete),
    AppConstants.secRecommendations: d.recommendations.isNotEmpty ? SectionStatus.complete : SectionStatus.optionalEmpty,
    AppConstants.secDocuments: docStatus(),
    AppConstants.secInterviewLocation: (d.interviewCountryCode.isNotEmpty && d.interviewCity.isNotEmpty)
        ? SectionStatus.complete
        : SectionStatus.missingRequired,
    AppConstants.secJointPrograms: d.selectedJointProgramIds.isNotEmpty ? SectionStatus.complete : SectionStatus.optionalEmpty,
    AppConstants.secReview: d.isSubmitted ? SectionStatus.complete : SectionStatus.missingRequired,
  };
});

final simulationReportProvider = StateProvider<MonteCarloReport?>((ref) => null);
