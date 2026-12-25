import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mohakaat_alminha/core/constants.dart';
import 'package:mohakaat_alminha/core/security.dart';
import 'package:mohakaat_alminha/data/config_loader.dart';
import 'package:mohakaat_alminha/main.dart';
import 'package:mohakaat_alminha/models/app_models.dart';
import 'package:mohakaat_alminha/services/eligibility_engine.dart';
import 'package:mohakaat_alminha/services/ocr_service.dart';
import 'package:mohakaat_alminha/services/scoring_engine.dart';
import 'package:mohakaat_alminha/services/simulation_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppConfigBundle config;

  setUpAll(() async {
    config = await ConfigLoader.loadAll();
  });

  group('Eligibility Engine Edge Cases', () {
    test('Age 20 is eligible; age 21 is ineligible at referenceDate 2027-01-01', () {
      final res20 = EligibilityEngine.evaluate(
        rules: config.eligibility,
        nationalityCode: 'EG',
        isFormerTurkishCitizen: false,
        birthDate: DateTime(2006, 1, 2), // 20 yrs old on 2027-01-01
        gradePercent: 85,
        targetMajorTrack: 'computer_engineering',
        enrolledInTurkishUniSameLevel: false,
        isGraduated: true,
      );
      expect(res20.ageAtReference, 20);
      expect(res20.status, EligibilityStatus.eligible);

      final res21 = EligibilityEngine.evaluate(
        rules: config.eligibility,
        nationalityCode: 'EG',
        isFormerTurkishCitizen: false,
        birthDate: DateTime(2006, 1, 1), // exactly 21 yrs old on 2027-01-01
        gradePercent: 85,
        targetMajorTrack: 'computer_engineering',
        enrolledInTurkishUniSameLevel: false,
        isGraduated: true,
      );
      expect(res21.ageAtReference, 21);
      expect(res21.status, EligibilityStatus.ineligible);
    });

    test('GPA boundaries: 69.9 fail, 70.0 pass general / fail medicine, 90.0 pass medicine', () {
      final g699 = EligibilityEngine.evaluate(
        rules: config.eligibility,
        nationalityCode: 'EG',
        isFormerTurkishCitizen: false,
        birthDate: DateTime(2008, 5, 1),
        gradePercent: 69.9,
        targetMajorTrack: 'computer_engineering',
        enrolledInTurkishUniSameLevel: false,
        isGraduated: true,
      );
      expect(g699.status, EligibilityStatus.ineligible);

      final g70Gen = EligibilityEngine.evaluate(
        rules: config.eligibility,
        nationalityCode: 'EG',
        isFormerTurkishCitizen: false,
        birthDate: DateTime(2008, 5, 1),
        gradePercent: 70.0,
        targetMajorTrack: 'computer_engineering',
        enrolledInTurkishUniSameLevel: false,
        isGraduated: true,
      );
      expect(g70Gen.status, EligibilityStatus.eligible);

      final g70Med = EligibilityEngine.evaluate(
        rules: config.eligibility,
        nationalityCode: 'EG',
        isFormerTurkishCitizen: false,
        birthDate: DateTime(2008, 5, 1),
        gradePercent: 70.0,
        targetMajorTrack: 'medicine',
        enrolledInTurkishUniSameLevel: false,
        isGraduated: true,
      );
      expect(g70Med.status, EligibilityStatus.ineligible);

      final g90Med = EligibilityEngine.evaluate(
        rules: config.eligibility,
        nationalityCode: 'EG',
        isFormerTurkishCitizen: false,
        birthDate: DateTime(2008, 5, 1),
        gradePercent: 90.0,
        targetMajorTrack: 'medicine',
        enrolledInTurkishUniSameLevel: false,
        isGraduated: true,
      );
      expect(g90Med.status, EligibilityStatus.eligible);
    });

    test('Turkish citizen, former citizen, and enrolled in Turkish uni are excluded', () {
      final tr = EligibilityEngine.evaluate(
        rules: config.eligibility,
        nationalityCode: 'TR',
        isFormerTurkishCitizen: false,
        birthDate: DateTime(2008, 5, 1),
        gradePercent: 95,
        targetMajorTrack: 'computer_engineering',
        enrolledInTurkishUniSameLevel: false,
        isGraduated: true,
      );
      expect(tr.status, EligibilityStatus.ineligible);

      final former = EligibilityEngine.evaluate(
        rules: config.eligibility,
        nationalityCode: 'EG',
        isFormerTurkishCitizen: true,
        birthDate: DateTime(2008, 5, 1),
        gradePercent: 95,
        targetMajorTrack: 'computer_engineering',
        enrolledInTurkishUniSameLevel: false,
        isGraduated: true,
      );
      expect(former.status, EligibilityStatus.ineligible);

      final enrolled = EligibilityEngine.evaluate(
        rules: config.eligibility,
        nationalityCode: 'EG',
        isFormerTurkishCitizen: false,
        birthDate: DateTime(2008, 5, 1),
        gradePercent: 95,
        targetMajorTrack: 'computer_engineering',
        enrolledInTurkishUniSameLevel: true,
        isGraduated: true,
      );
      expect(enrolled.status, EligibilityStatus.ineligible);
    });

    test('Final-year student conditional before Aug 2027, review if missing docs, fail if after Aug', () {
      final cond = EligibilityEngine.evaluate(
        rules: config.eligibility,
        nationalityCode: 'EG',
        isFormerTurkishCitizen: false,
        birthDate: DateTime(2009, 3, 1),
        gradePercent: 88,
        targetMajorTrack: 'computer_engineering',
        enrolledInTurkishUniSameLevel: false,
        isGraduated: false,
        expectedGraduationDate: DateTime(2027, 6, 30),
        hasEnrollmentProof: true,
        hasCurrentTranscript: true,
      );
      expect(cond.status, EligibilityStatus.conditional);

      final review = EligibilityEngine.evaluate(
        rules: config.eligibility,
        nationalityCode: 'EG',
        isFormerTurkishCitizen: false,
        birthDate: DateTime(2009, 3, 1),
        gradePercent: 88,
        targetMajorTrack: 'computer_engineering',
        enrolledInTurkishUniSameLevel: false,
        isGraduated: false,
        expectedGraduationDate: DateTime(2027, 6, 30),
        hasEnrollmentProof: false,
        hasCurrentTranscript: false,
      );
      expect(review.status, EligibilityStatus.humanReview);

      final lateGrad = EligibilityEngine.evaluate(
        rules: config.eligibility,
        nationalityCode: 'EG',
        isFormerTurkishCitizen: false,
        birthDate: DateTime(2009, 3, 1),
        gradePercent: 88,
        targetMajorTrack: 'computer_engineering',
        enrolledInTurkishUniSameLevel: false,
        isGraduated: false,
        expectedGraduationDate: DateTime(2027, 9, 1),
        hasEnrollmentProof: true,
        hasCurrentTranscript: true,
      );
      expect(lateGrad.status, EligibilityStatus.ineligible);
    });
  });

  group('Joint Programs Config Check', () {
    test('YTB-IsDB 2027 Arab countries include Yemen/Sudan/etc. and exclude Egypt', () {
      final isdb = config.jointPrograms.firstWhere((p) => p.id == 'ytb_isdb');
      for (final code in ['KM', 'DJ', 'MR', 'SO', 'SD', 'YE']) {
        expect(isdb.isCountryEligible(code), isTrue, reason: '$code should be eligible');
      }
      expect(isdb.isCountryEligible('EG'), isFalse, reason: 'EG is not in IsDB bachelor list');
    });
  });

  group('Scoring Formulas & Limits', () {
    test('Grades formula: 35 * (G - M) / (100 - M)', () {
      expect(ScoringEngine.calculateGradesScore(gradePercent: 69.9, minGradeM: 70), 0.0);
      expect(ScoringEngine.calculateGradesScore(gradePercent: 70.0, minGradeM: 70), 0.0);
      expect(ScoringEngine.calculateGradesScore(gradePercent: 85.0, minGradeM: 70), closeTo(17.5, 0.001));
      expect(ScoringEngine.calculateGradesScore(gradePercent: 100.0, minGradeM: 70), closeTo(35.0, 0.001));
      expect(ScoringEngine.calculateGradesScore(gradePercent: 95.0, minGradeM: 90), closeTo(17.5, 0.001));
    });

    test('Activities without proof score strictly 0', () {
      final (score, items) = ScoringEngine.calculateActivitiesScore(
        activities: [
          ActivityEntry(id: '1', title: 'No proof', attachmentPath: '', hours: 100, relatedToTargetMajor: true, depthLevel: 2),
        ],
        referenceDate: config.eligibility.referenceDate,
      );
      expect(score, 0.0);
      expect(items.first.total, 0.0);
    });

    test('Recommendation count does NOT increase score (best letter only)', () {
      final oneStrong = [
        RecommendationLetter(id: '1', authorName: 'A', contact: 'a@x.com', knownDuration: '2y', pagePaths: ['p1.jpg']),
      ];
      final twentyOne = List.generate(
        21,
        (i) => RecommendationLetter(
          id: '$i',
          authorName: 'Author $i',
          contact: 'a@x.com',
          knownDuration: '2y',
          pagePaths: ['p.jpg'],
        ),
      );
      expect(config.eligibility.maxRecommendations, 20);
      expect(config.eligibility.maxPreferences, 12);
      final s1 = ScoringEngine.evaluateBestRecommendation(oneStrong)!.score;
      final s21 = ScoringEngine.evaluateBestRecommendation(twentyOne)!.score;
      expect(s1, equals(s21));
      expect(s1, 10.0);
    });

    test('3001-char letter receives writing penalty & stays bounded', () {
      final longText = 'هندسة الحاسوب تركيا خطة مشروع ' * 105; // > 3000 chars
      expect(longText.length > 3000, isTrue);
      final eval = ScoringEngine.evaluateLetterLocally(longText);
      expect(eval.total <= 25.0, isTrue);
      expect(eval.sourceLabelAr, AppConstants.localEvalLabelAr);
    });
  });

  group('File Validation & Wrong Document Detection', () {
    test('Rejects empty, corrupt PDF, wrong extension, oversized, and blank image', () {
      expect(
        OcrService.validateBytes(fileName: 'a.pdf', bytes: Uint8List(0), rules: config.eligibility).valid,
        isFalse,
      );
      expect(
        OcrService.validateBytes(fileName: 'bad.pdf', bytes: Uint8List.fromList([1, 2, 3, 4]), rules: config.eligibility).valid,
        isFalse,
      );
      expect(
        OcrService.validateBytes(fileName: 'doc.exe', bytes: Uint8List(100), rules: config.eligibility).valid,
        isFalse,
      );
      expect(
        OcrService.validateBytes(fileName: 'big.pdf', bytes: Uint8List(5242881), rules: config.eligibility).valid,
        isFalse,
      );

      final blank = img.Image(width: 100, height: 100);
      img.fill(blank, color: img.ColorRgb8(255, 255, 255));
      final pngBytes = Uint8List.fromList(img.encodePng(blank));
      expect(
        OcrService.validateBytes(fileName: 'blank.png', bytes: pngBytes, rules: config.eligibility).valid,
        isFalse,
      );
    });

    test('Detects ID/passport accidentally uploaded in diploma slot', () {
      final res = OcrService.evaluateExtractedText(
        slot: 'diploma',
        extractedText: 'REPUBLIC PASSPORT IDENTITY DOCUMENT NATIONALITY DATE OF BIRTH',
        confidence: 88,
        draft: ApplicationDraft(firstName: 'Omar', lastName: 'Khaled'),
      );
      expect(res.status, 'mismatch');
    });
  });

  group('Simulation Determinism, Tie-break & Seat Exhaustion', () {
    test('Tie-break ranks higher interview score first, then higher grades', () {
      const a = SyntheticApplicant(
        id: 1, countryCode: 'EG', gradePercent: 92, fileScore: 80, examScore: 80, interviewScore: 85, finalScore: 81.5, preferences: [],
      );
      const b = SyntheticApplicant(
        id: 2, countryCode: 'EG', gradePercent: 95, fileScore: 80, examScore: 80, interviewScore: 82, finalScore: 81.5, preferences: [],
      );
      expect(SimulationEngine.compareApplicants(a, b) < 0, isTrue);
    });

    test('Exhausted seats produce waitlisted (not accepted)', () {
      final zeroSeats = {for (final p in config.programs) p.id: 0};
      final run = SimulationEngine.runSinglePlacement(
        seed: 42,
        applicantsCount: 50,
        config: config,
        userCountryCode: 'EG',
        userGradePercent: 99,
        userFileScore: 99,
        userExamScore: 99,
        userInterviewScore: 99,
        userPreferences: [config.programs.first.id],
        overrideProgramSeats: zeroSeats,
      );
      expect(run.accepted, isFalse);
    });

    test('Same seed produces identical deterministic placement & Monte Carlo output', () {
      final d = ApplicationDraft(
        nationalityCode: 'EG',
        gradeValue: 92,
        gradeMax: 100,
        preferenceProgramIds: ['metu_ceng_en', 'itu_ceng_en'],
        latestExamScore: 78,
        latestInterviewScore: 80,
      );
      final b = ScoringEngine.evaluateFile(draft: d, config: config);
      final r1 = SimulationEngine.runMonteCarlo(draft: d, breakdown: b, config: config, isEligible: true, seedOverride: 9999);
      final r2 = SimulationEngine.runMonteCarlo(draft: d, breakdown: b, config: config, isEligible: true, seedOverride: 9999);
      expect(r1.acceptancePct, equals(r2.acceptancePct));
      expect(r1.percentileRank, equals(r2.percentileRank));
      expect(r1.sampleRun.userRank, equals(r2.sampleRun.userRank));
    });
  });

  group('Security, Encrypted Backup & Draft Restoration', () {
    test('AES-256-GCM backup encrypt/decrypt roundtrip and PII scrubber', () async {
      final orig = jsonEncode(ApplicationDraft(firstName: 'أحمد', lastName: 'علي', letterOfIntent: 'hello').toJson());
      final enc = await SecurityService.encryptBackup(orig, 'StrongPass123');
      final dec = await SecurityService.decryptBackup(enc, 'StrongPass123');
      final restored = ApplicationDraft.fromJson(jsonDecode(dec) as Map<String, dynamic>);
      expect(restored.firstName, 'أحمد');
      expect(restored.letterOfIntent, 'hello');

      final scrubbed = SecurityService.scrubPiiForAi(
        'اسمي أحمد علي وبريدي test@example.com وهاتفي 01012345678',
        knownNames: ['أحمد', 'علي'],
      );
      expect(scrubbed.contains('أحمد'), isFalse);
      expect(scrubbed.contains('test@example.com'), isFalse);
      expect(scrubbed.contains('01012345678'), isFalse);
    });
  });

  group('Widget & Question Bank Verification', () {
    test('Question bank has at least 300 original questions', () {
      expect(config.questionBank.length >= 300, isTrue);
    });

    testWidgets('WelcomeScreen renders persistent disclaimer banner in Arabic RTL', (tester) async {
      await tester.pumpWidget(const ProviderScope(child: MohakaatAlMinhaApp()));
      await tester.pumpAndSettle();
      expect(find.text(AppConstants.disclaimerBannerAr), findsOneWidget);
      expect(find.byType(MaterialApp), findsOneWidget);
    });
  });
}
