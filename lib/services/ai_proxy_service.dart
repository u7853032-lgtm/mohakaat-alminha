import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../core/security.dart';
import '../models/app_models.dart';
import 'eligibility_engine.dart';
import 'scoring_engine.dart';

class AiProxySettings {
  final String proxyUrl; // Empty means offline local mode only (NO keys inside APK!)
  final String provider; // gemini | openai
  final bool explicitConsent;

  const AiProxySettings({
    this.proxyUrl = '',
    this.provider = 'gemini',
    this.explicitConsent = false,
  });

  bool get isConfigured => proxyUrl.trim().startsWith('https://');
}

class AiProxyService {
  /// Evaluates Letter of Intent & non-sensitive activities ONLY if:
  /// 1) Backend HTTPS Proxy URL is configured
  /// 2) User gave explicit consent
  /// 3) User age >= 18
  /// Never sends ID, passport, certificates, religion, ethnicity, income, or contact info!
  static Future<LetterEvaluationResult> evaluateLetter({
    required ApplicationDraft draft,
    required AppConfigBundle config,
    required AiProxySettings settings,
  }) async {
    final localFallback = ScoringEngine.evaluateLetterLocally(
      draft.letterOfIntent,
      majorLabel: config.trackLabel(draft.targetMajorTrack, true),
    );

    if (!settings.isConfigured || !settings.explicitConsent) {
      return localFallback;
    }

    final dob = DateTime.tryParse(draft.birthDate);
    if (dob == null) {
      return localFallback;
    }
    final age = EligibilityEngine.calculateAge(dob, DateTime.now());
    if (age < config.eligibility.aiMinAge) {
      // Strictly do not call cloud AI for users under 18
      return LetterEvaluationResult(
        total: localFallback.total,
        sourceLabelAr: '${AppConstants.localEvalLabelAr} (AI محظور لمن هم دون ${config.eligibility.aiMinAge} عاماً)',
        sourceLabelEn: '${AppConstants.localEvalLabelEn} (AI disabled for users under ${config.eligibility.aiMinAge})',
        usedAi: false,
        criteria: localFallback.criteria,
      );
    }

    // Scrub names, emails, phones, and ID numbers from non-sensitive text only
    final sanitizedLetter = SecurityService.scrubPiiForAi(
      draft.letterOfIntent,
      knownNames: draft.knownNames,
    );
    final sanitizedActivities = draft.activities
        .map((a) => {
              'type': a.type,
              'title': SecurityService.scrubPiiForAi(a.title, knownNames: draft.knownNames),
              'role': SecurityService.scrubPiiForAi(a.role, knownNames: draft.knownNames),
              'hours': a.hours,
            })
        .toList();

    try {
      final uri = Uri.parse(settings.proxyUrl.trim());
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'provider': settings.provider,
              'task': 'evaluate_letter_rubric',
              'targetMajor': draft.targetMajorTrack,
              'letterOfIntent': sanitizedLetter,
              'activitiesSummary': sanitizedActivities,
              'instruction': 'Evaluate honestly using 5 criteria (0-5 each). Do NOT fabricate achievements.',
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        return localFallback;
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final rawCriteria = (data['criteria'] as List?) ?? [];
      if (rawCriteria.length < 5) return localFallback;

      final parsed = rawCriteria.take(5).map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return LetterCriterionDetail(
          key: (m['key'] ?? 'item').toString(),
          labelAr: (m['labelAr'] ?? '').toString(),
          labelEn: (m['labelEn'] ?? '').toString(),
          score: ((m['score'] as num?)?.toDouble() ?? 0).clamp(0.0, 5.0),
          reasonAr: (m['reasonAr'] ?? '').toString(),
          citedSentence: (m['citedSentence'] ?? '').toString(),
          suggestionAr: (m['suggestionAr'] ?? '').toString(),
        );
      }).toList();

      final total = parsed.fold<double>(0.0, (s, c) => s + c.score).clamp(0.0, 25.0);
      return LetterEvaluationResult(
        total: total,
        sourceLabelAr: 'تقييم AI عبر Proxy (${settings.provider.toUpperCase()})',
        sourceLabelEn: 'AI Proxy evaluation (${settings.provider.toUpperCase()})',
        usedAi: true,
        criteria: parsed,
      );
    } catch (_) {
      return localFallback;
    }
  }
}
