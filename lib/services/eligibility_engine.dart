import '../models/app_models.dart';

enum EligibilityStatus {
  eligible, // مؤهل
  conditional, // مشروط (e.g. final-year student graduating before August)
  humanReview, // مراجعة بشرية
  ineligible, // غير مؤهل
}

class EligibilityResult {
  final EligibilityStatus status;
  final int ageAtReference;
  final double requiredMinGrade;
  final List<String> reasonsAr;
  final List<String> reasonsEn;

  const EligibilityResult({
    required this.status,
    required this.ageAtReference,
    required this.requiredMinGrade,
    required this.reasonsAr,
    required this.reasonsEn,
  });

  bool get canProceed =>
      status == EligibilityStatus.eligible ||
      status == EligibilityStatus.conditional ||
      status == EligibilityStatus.humanReview;

  String statusLabel(bool isAr) {
    switch (status) {
      case EligibilityStatus.eligible:
        return isAr ? 'مؤهل' : 'Eligible';
      case EligibilityStatus.conditional:
        return isAr ? 'مؤهل بشكل مشروط' : 'Conditionally Eligible';
      case EligibilityStatus.humanReview:
        return isAr ? 'مراجعة بشرية مطلوبة' : 'Human Review Required';
      case EligibilityStatus.ineligible:
        return isAr ? 'غير مؤهل' : 'Ineligible';
    }
  }
}

class EligibilityEngine {
  static int calculateAge(DateTime birthDate, DateTime referenceDate) {
    var age = referenceDate.year - birthDate.year;
    if (referenceDate.month < birthDate.month ||
        (referenceDate.month == birthDate.month && referenceDate.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  static EligibilityResult evaluate({
    required EligibilityRulesConfig rules,
    required String nationalityCode,
    required bool isFormerTurkishCitizen,
    required DateTime? birthDate,
    required double gradePercent,
    required String targetMajorTrack,
    required bool enrolledInTurkishUniSameLevel,
    required bool isGraduated,
    DateTime? expectedGraduationDate,
    bool hasEnrollmentProof = false,
    bool hasCurrentTranscript = false,
    String secondNationalityCode = '',
  }) {
    final reasonsAr = <String>[];
    final reasonsEn = <String>[];
    var isHardFail = false;
    var needsConditional = false;
    var needsHumanReview = false;

    final isHealth = rules.healthScienceMajors.contains(targetMajorTrack);
    final minGrade = isHealth ? rules.minGradeHealthSciences : rules.minGradeGeneral;

    // 1. Nationality check
    if (rules.excludedNationalities.contains(nationalityCode.toUpperCase()) ||
        (secondNationalityCode.isNotEmpty &&
            rules.excludedNationalities.contains(secondNationalityCode.toUpperCase()))) {
      isHardFail = true;
      reasonsAr.add('مواطنو تركيا (أو حاملو الجنسية التركية كجنسية ثانية) غير مؤهلين للمنحة.');
      reasonsEn.add('Turkish citizens (including dual citizens) are ineligible.');
    }
    if (isFormerTurkishCitizen) {
      isHardFail = true;
      reasonsAr.add('من فقدوا الجنسية التركية غير مؤهلين وفق الشروط المعتمدة.');
      reasonsEn.add('Former Turkish citizens who lost citizenship are ineligible.');
    }

    // 2. Currently enrolled in Turkish university at the same level
    if (enrolledInTurkishUniSameLevel) {
      isHardFail = true;
      reasonsAr.add('لا يُقبل الطالب المقيد حالياً بجامعة تركية في نفس المستوى الدراسي.');
      reasonsEn.add('Applicants currently enrolled at a Turkish university at the same level are excluded.');
    }

    // 3. Age check (< 21 at referenceDate)
    var age = 0;
    if (birthDate == null) {
      needsHumanReview = true;
      reasonsAr.add('تاريخ الميلاد غير مكتمل؛ يتطلب التحقق من العمر.');
      reasonsEn.add('Birth date is missing; age verification required.');
    } else {
      age = calculateAge(birthDate, rules.referenceDate);
      if (age >= rules.undergraduateMaxAge) {
        isHardFail = true;
        reasonsAr.add(
          'العمر عند تاريخ المرجع (${rules.referenceDate.toIso8601String().split("T").first}) هو $age سنة، ويجب أن يكون أقل من ${rules.undergraduateMaxAge}.',
        );
        reasonsEn.add(
          'Age at reference date (${rules.referenceDate.toIso8601String().split("T").first}) is $age; must be under ${rules.undergraduateMaxAge}.',
        );
      } else if (age < 15) {
        needsHumanReview = true;
        reasonsAr.add('العمر أقل من 15 سنة؛ يفضّل المراجعة البشرية لموقف التخرج المبكر.');
        reasonsEn.add('Age is under 15; human review recommended for early graduation.');
      }
    }

    // 4. Grade check
    if (gradePercent < minGrade) {
      isHardFail = true;
      reasonsAr.add(
        'المعدل ${gradePercent.toStringAsFixed(1)}% أقل من الحد الأدنى المطلوب (${minGrade.toStringAsFixed(0)}%) ${isHealth ? "للتخصصات الطبية" : "للبكالوريوس العام"}.',
      );
      reasonsEn.add(
        'GPA ${gradePercent.toStringAsFixed(1)}% is below the required minimum (${minGrade.toStringAsFixed(0)}%) ${isHealth ? "for health sciences" : "for general undergraduate"}.',
      );
    } else if (gradePercent > 100.0) {
      needsHumanReview = true;
      reasonsAr.add('النسبة المدخلة تتجاوز 100%؛ يرجى مراجعة طريقة التحويل.');
      reasonsEn.add('Entered percentage exceeds 100%; please verify conversion.');
    }

    // 5. Final-year student check (graduating before August of application year)
    if (!isGraduated) {
      needsConditional = true;
      if (expectedGraduationDate == null) {
        needsHumanReview = true;
        reasonsAr.add('طالب سنة نهائية بدون تاريخ تخرج متوقع؛ يجب تحديد التاريخ قبل أغسطس ${rules.applicationYear}.');
        reasonsEn.add('Final-year student missing expected graduation date (must be before August ${rules.applicationYear}).');
      } else if (expectedGraduationDate.isAfter(rules.maxGraduationDate)) {
        isHardFail = true;
        reasonsAr.add(
          'تاريخ التخرج المتوقع بعد الموعد المسموح (${rules.maxGraduationDate.toIso8601String().split("T").first}). يجب التخرج قبل أغسطس ${rules.applicationYear}.',
        );
        reasonsEn.add(
          'Expected graduation date is after the cutoff (${rules.maxGraduationDate.toIso8601String().split("T").first}). Must graduate before August ${rules.applicationYear}.',
        );
      } else {
        reasonsAr.add(
          'أهلية مشروطة: طالب سنة نهائية، ويتطلب إتمام التخرج قبل أغسطس ${rules.applicationYear} مع إرفاق إفادة قيد وكشف درجات حالي.',
        );
        reasonsEn.add(
          'Conditional eligibility: final-year student must graduate before August ${rules.applicationYear} with enrollment proof and current transcript.',
        );
        if (!hasEnrollmentProof || !hasCurrentTranscript) {
          needsHumanReview = true;
          reasonsAr.add('نقص مرفق لطالب السنة النهائية: تأكد من إرفاق إفادة القيد وكشف الدرجات الحالي.');
          reasonsEn.add('Missing final-year attachments: attach enrollment certificate and current transcript.');
        }
      }
    }

    if (isHardFail) {
      return EligibilityResult(
        status: EligibilityStatus.ineligible,
        ageAtReference: age,
        requiredMinGrade: minGrade,
        reasonsAr: reasonsAr,
        reasonsEn: reasonsEn,
      );
    }
    if (needsHumanReview) {
      return EligibilityResult(
        status: EligibilityStatus.humanReview,
        ageAtReference: age,
        requiredMinGrade: minGrade,
        reasonsAr: reasonsAr,
        reasonsEn: reasonsEn,
      );
    }
    if (needsConditional) {
      return EligibilityResult(
        status: EligibilityStatus.conditional,
        ageAtReference: age,
        requiredMinGrade: minGrade,
        reasonsAr: reasonsAr,
        reasonsEn: reasonsEn,
      );
    }
    reasonsAr.add('مستوفي لجميع الشروط الأساسية الأولية (العمر، المعدل، الجنسية، وعدم القيد بجامعة تركية).');
    reasonsEn.add('Meets all primary baseline eligibility rules (age, GPA, nationality, no Turkish university enrollment).');
    return EligibilityResult(
      status: EligibilityStatus.eligible,
      ageAtReference: age,
      requiredMinGrade: minGrade,
      reasonsAr: reasonsAr,
      reasonsEn: reasonsEn,
    );
  }
}
