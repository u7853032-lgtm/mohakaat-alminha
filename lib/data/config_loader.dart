import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/app_models.dart';
import 'database.dart';

class ConfigLoader {
  static Future<Map<String, dynamic>> _loadJsonAsset(String path) async {
    final raw = await rootBundle.loadString(path);
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  static Future<AppConfigBundle> loadAll({AppDatabase? db}) async {
    final overrides = db != null ? await db.getAllConfigOverrides() : <String, String>{};

    Future<Map<String, dynamic>> resolve(String overrideKey, String assetPath) async {
      final ov = overrides[overrideKey];
      if (ov != null && ov.trim().isNotEmpty) {
        try {
          return jsonDecode(ov) as Map<String, dynamic>;
        } catch (_) {
          // Fallback to bundled asset if override JSON is invalid
        }
      }
      return _loadJsonAsset(assetPath);
    }

    final eligJson = await resolve('eligibility', 'config/eligibility_rules.json');
    final datesJson = await resolve('dates', 'config/scholarship_dates.json');
    final weightsJson = await resolve('weights', 'config/scoring_weights.json');
    final countriesJson = await resolve('countries', 'config/countries.json');
    final jointJson = await resolve('joint', 'config/joint_programs.json');
    final uniProgJson = await resolve('programs', 'config/universities_programs.json');
    final compatJson = await resolve('compatibility', 'config/compatibility_matrix.json');
    final questionsJson = await resolve('questions', 'config/questions_bank.json');
    final simJson = await resolve('simulation', 'config/simulation_config.json');
    final interviewJson = await resolve('interview', 'config/interview_questions.json');

    final compatGroups = <String, List<String>>{};
    final rawGroups = (compatJson['groups'] as Map<String, dynamic>?) ?? {};
    for (final e in rawGroups.entries) {
      compatGroups[e.key] = List<String>.from(e.value as List);
    }

    final trackLabels = <String, Map<String, String>>{};
    final rawLabels = (compatJson['trackLabels'] as Map<String, dynamic>?) ?? {};
    for (final e in rawLabels.entries) {
      final v = Map<String, dynamic>.from(e.value as Map);
      trackLabels[e.key] = {
        'ar': (v['ar'] ?? e.key).toString(),
        'en': (v['en'] ?? e.key).toString(),
      };
    }

    return AppConfigBundle(
      eligibility: EligibilityRulesConfig.fromJson(eligJson),
      dates: ScholarshipDatesConfig.fromJson(datesJson),
      weights: ScoringWeightsConfig.fromJson(weightsJson),
      countries: ((countriesJson['countries'] as List?) ?? [])
          .map((e) => CountryInfo.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      jointPrograms: ((jointJson['programs'] as List?) ?? [])
          .map((e) => JointProgramInfo.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      universities: ((uniProgJson['universities'] as List?) ?? [])
          .map((e) => UniversityInfo.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      programs: ((uniProgJson['programs'] as List?) ?? [])
          .map((e) => ProgramInfo.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      compatibilityGroups: compatGroups,
      trackLabels: trackLabels,
      questionBank: ((questionsJson['questions'] as List?) ?? [])
          .map((e) => BankQuestion.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      simulation: SimulationConfig.fromJson(simJson),
      interviewQuestions: ((interviewJson['generalQuestions'] as List?) ?? [])
          .map((e) => InterviewQuestionTemplate.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
