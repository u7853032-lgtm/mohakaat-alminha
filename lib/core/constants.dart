class AppConstants {
  static const String appNameAr = 'محاكي المنحة التركية';
  static const String appNameEn = 'Scholarship Simulator';

  static const String disclaimerBannerAr =
      'محاكاة تدريبية غير رسمية. لا يُرسل أي طلب حقيقي.';
  static const String disclaimerBannerEn =
      'Unofficial practice simulation. No real application is submitted.';

  static const String simulationDisclaimerAr =
      'متقدمون وهميون وأوزان مفترضة. ليست فرصتك الحقيقية في المنحة.';
  static const String simulationDisclaimerEn =
      'Synthetic applicants and assumed weights. Not your real scholarship odds.';

  static const String ocrWarningAr =
      'ملاحظة: «البيانات متطابقة» لا تعني أن الوثيقة أصلية.';
  static const String ocrWarningEn =
      'Note: "Data matches" does not mean the document is authentic.';

  static const String localEvalLabelAr = 'تقييم مبسط بدون AI';
  static const String localEvalLabelEn = 'Simplified evaluation without AI';

  static const String defaultAdminPin = '2027';
  static const String secureDbKeyName = 'mohakaat_sqlcipher_db_key_v1';
  static const String secureAdminPinKey = 'mohakaat_admin_pin_hash_v1';
  static const String secureAdminSaltKey = 'mohakaat_admin_pin_salt_v1';

  static const List<String> sensitiveFieldNames = [
    'religion',
    'ethnicity',
    'disability',
    'familyIncome',
    'idNumber',
    'passportNumber',
    'email',
    'phone',
    'landline',
    'mobile',
    'street',
    'building',
    'apartment',
    'permanentAddress',
    'socialMedia',
  ];

  // Section IDs for navigation & status badges
  static const String secPersonal = 'personal';
  static const String secFamily = 'family';
  static const String secContact = 'contact';
  static const String secEducation = 'education';
  static const String secLanguages = 'languages';
  static const String secExperience = 'experience';
  static const String secTests = 'tests';
  static const String secActivities = 'activities';
  static const String secTurkey = 'turkey';
  static const String secTerms = 'terms';
  static const String secPreferences = 'preferences';
  static const String secLetter = 'letter';
  static const String secRecommendations = 'recommendations';
  static const String secDocuments = 'documents';
  static const String secInterviewLocation = 'interview_location';
  static const String secJointPrograms = 'joint_programs';
  static const String secReview = 'review';
}

enum SectionStatus {
  missingRequired, // Red
  optionalEmpty, // Yellow
  complete, // Green
  needsReview, // Orange
}
