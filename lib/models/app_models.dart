import 'dart:convert';

class ConfigMetadata {
  final String version;
  final String date;
  final String source;

  const ConfigMetadata({
    required this.version,
    required this.date,
    required this.source,
  });

  factory ConfigMetadata.fromJson(Map<String, dynamic> j) => ConfigMetadata(
        version: (j['version'] ?? '1.0').toString(),
        date: (j['date'] ?? '').toString(),
        source: (j['source'] ?? '').toString(),
      );
}

class EligibilityRulesConfig {
  final ConfigMetadata meta;
  final DateTime referenceDate;
  final int applicationYear;
  final DateTime maxGraduationDate;
  final int undergraduateMaxAge;
  final double minGradeGeneral;
  final double minGradeHealthSciences;
  final List<String> healthScienceMajors;
  final List<String> excludedNationalities;
  final int stipendUndergraduateTl;
  final int maxPreferences;
  final int maxRecommendations;
  final int maxStatementChars;
  final int maxDocumentSizeBytes;
  final List<String> allowedDocumentExtensions;
  final int aiMinAge;

  const EligibilityRulesConfig({
    required this.meta,
    required this.referenceDate,
    required this.applicationYear,
    required this.maxGraduationDate,
    required this.undergraduateMaxAge,
    required this.minGradeGeneral,
    required this.minGradeHealthSciences,
    required this.healthScienceMajors,
    required this.excludedNationalities,
    required this.stipendUndergraduateTl,
    required this.maxPreferences,
    required this.maxRecommendations,
    required this.maxStatementChars,
    required this.maxDocumentSizeBytes,
    required this.allowedDocumentExtensions,
    required this.aiMinAge,
  });

  factory EligibilityRulesConfig.fromJson(Map<String, dynamic> j) {
    final stipendMap = (j['monthlyStipendTl'] as Map<String, dynamic>?) ?? {};
    return EligibilityRulesConfig(
      meta: ConfigMetadata.fromJson(j),
      referenceDate: DateTime.tryParse(j['referenceDate']?.toString() ?? '') ?? DateTime(2027, 1, 1),
      applicationYear: (j['applicationYear'] as num?)?.toInt() ?? 2027,
      maxGraduationDate: DateTime.tryParse(j['maxGraduationDate']?.toString() ?? '') ?? DateTime(2027, 7, 31),
      undergraduateMaxAge: (j['undergraduateMaxAge'] as num?)?.toInt() ?? 21,
      minGradeGeneral: (j['minGradeGeneral'] as num?)?.toDouble() ?? 70.0,
      minGradeHealthSciences: (j['minGradeHealthSciences'] as num?)?.toDouble() ?? 90.0,
      healthScienceMajors: List<String>.from(j['healthScienceMajors'] ?? ['medicine', 'dentistry', 'pharmacy']),
      excludedNationalities: List<String>.from(j['excludedNationalities'] ?? ['TR']),
      stipendUndergraduateTl: (stipendMap['undergraduate'] as num?)?.toInt() ?? 6500,
      maxPreferences: (j['maxPreferences'] as num?)?.toInt() ?? 12,
      maxRecommendations: (j['maxRecommendations'] as num?)?.toInt() ?? 20,
      maxStatementChars: (j['maxStatementChars'] as num?)?.toInt() ?? 3000,
      maxDocumentSizeBytes: (j['maxDocumentSizeBytes'] as num?)?.toInt() ?? 5242880,
      allowedDocumentExtensions: List<String>.from(j['allowedDocumentExtensions'] ?? ['pdf', 'jpg', 'jpeg', 'png', 'gif']),
      aiMinAge: (j['aiMinAge'] as num?)?.toInt() ?? 18,
    );
  }
}

class ScholarshipMilestone {
  final String id;
  final DateTime date;
  final String titleAr;
  final String titleEn;

  const ScholarshipMilestone({
    required this.id,
    required this.date,
    required this.titleAr,
    required this.titleEn,
  });

  factory ScholarshipMilestone.fromJson(Map<String, dynamic> j) => ScholarshipMilestone(
        id: j['id'].toString(),
        date: DateTime.tryParse(j['date']?.toString() ?? '') ?? DateTime(2027, 1, 10),
        titleAr: (j['titleAr'] ?? '').toString(),
        titleEn: (j['titleEn'] ?? '').toString(),
      );
}

class ScholarshipDatesConfig {
  final ConfigMetadata meta;
  final DateTime applicationOpen;
  final DateTime applicationClose;
  final DateTime resultsExpected;
  final List<ScholarshipMilestone> milestones;

  const ScholarshipDatesConfig({
    required this.meta,
    required this.applicationOpen,
    required this.applicationClose,
    required this.resultsExpected,
    required this.milestones,
  });

  factory ScholarshipDatesConfig.fromJson(Map<String, dynamic> j) => ScholarshipDatesConfig(
        meta: ConfigMetadata.fromJson(j),
        applicationOpen: DateTime.tryParse(j['applicationOpen']?.toString() ?? '') ?? DateTime(2027, 1, 10),
        applicationClose: DateTime.tryParse(j['applicationClose']?.toString() ?? '') ?? DateTime(2027, 2, 20),
        resultsExpected: DateTime.tryParse(j['resultsExpected']?.toString() ?? '') ?? DateTime(2027, 8, 5),
        milestones: ((j['milestones'] as List?) ?? [])
            .map((e) => ScholarshipMilestone.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class ScoringWeightsConfig {
  final ConfigMetadata meta;
  final double gradesWeight;
  final double activitiesWeight;
  final double letterWeight;
  final double coherenceWeight;
  final double goalsWeight;
  final int activitiesTopCount;
  final int activitiesMaxPerItem;
  final double finalFileWeight;
  final double finalExamWeight;
  final double finalInterviewWeight;
  final int interviewInviteMultiplier;

  const ScoringWeightsConfig({
    required this.meta,
    required this.gradesWeight,
    required this.activitiesWeight,
    required this.letterWeight,
    required this.coherenceWeight,
    required this.goalsWeight,
    required this.activitiesTopCount,
    required this.activitiesMaxPerItem,
    required this.finalFileWeight,
    required this.finalExamWeight,
    required this.finalInterviewWeight,
    required this.interviewInviteMultiplier,
  });

  factory ScoringWeightsConfig.fromJson(Map<String, dynamic> j) {
    final fw = (j['fileWeights'] as Map<String, dynamic>?) ?? {};
    final fin = (j['finalWeights'] as Map<String, dynamic>?) ?? {};
    return ScoringWeightsConfig(
      meta: ConfigMetadata.fromJson(j),
      gradesWeight: (fw['grades'] as num?)?.toDouble() ?? 35,
      activitiesWeight: (fw['activities'] as num?)?.toDouble() ?? 15,
      letterWeight: (fw['letterOfIntent'] as num?)?.toDouble() ?? 25,
      coherenceWeight: (fw['preferenceCoherence'] as num?)?.toDouble() ?? 15,
      goalsWeight: (fw['goalClarity'] as num?)?.toDouble() ?? 10,
      activitiesTopCount: (j['activitiesTopCount'] as num?)?.toInt() ?? 4,
      activitiesMaxPerItem: (j['activitiesMaxPerItem'] as num?)?.toInt() ?? 8,
      finalFileWeight: (fin['file'] as num?)?.toDouble() ?? 0.40,
      finalExamWeight: (fin['exam'] as num?)?.toDouble() ?? 0.30,
      finalInterviewWeight: (fin['interview'] as num?)?.toDouble() ?? 0.30,
      interviewInviteMultiplier: (j['interviewInviteMultiplier'] as num?)?.toInt() ?? 3,
    );
  }
}

class CountryInfo {
  final String code;
  final String nameAr;
  final String nameEn;
  final List<String> interviewCities;
  final double quotaShare;

  const CountryInfo({
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.interviewCities,
    required this.quotaShare,
  });

  factory CountryInfo.fromJson(Map<String, dynamic> j) => CountryInfo(
        code: (j['code'] ?? '').toString(),
        nameAr: (j['nameAr'] ?? '').toString(),
        nameEn: (j['nameEn'] ?? '').toString(),
        interviewCities: List<String>.from(j['interviewCities'] ?? []),
        quotaShare: (j['quotaShare'] as num?)?.toDouble() ?? 0.03,
      );
}

class JointProgramInfo {
  final String id;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;
  final List<String> eligibleArabCountries;
  final List<String> eligibleOtherCountries;
  final bool hasLoanRepayment;
  final String loanNoteAr;
  final String loanNoteEn;
  final String verificationWarningAr;
  final String verificationWarningEn;

  const JointProgramInfo({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.eligibleArabCountries,
    required this.eligibleOtherCountries,
    required this.hasLoanRepayment,
    required this.loanNoteAr,
    required this.loanNoteEn,
    required this.verificationWarningAr,
    required this.verificationWarningEn,
  });

  bool isCountryEligible(String code) =>
      eligibleArabCountries.contains(code) || eligibleOtherCountries.contains(code);

  factory JointProgramInfo.fromJson(Map<String, dynamic> j) => JointProgramInfo(
        id: (j['id'] ?? '').toString(),
        nameAr: (j['nameAr'] ?? '').toString(),
        nameEn: (j['nameEn'] ?? '').toString(),
        descriptionAr: (j['descriptionAr'] ?? '').toString(),
        descriptionEn: (j['descriptionEn'] ?? '').toString(),
        eligibleArabCountries: List<String>.from(j['eligibleArabCountries'] ?? []),
        eligibleOtherCountries: List<String>.from(j['eligibleOtherCountries'] ?? []),
        hasLoanRepayment: j['hasLoanRepayment'] == true,
        loanNoteAr: (j['loanNoteAr'] ?? '').toString(),
        loanNoteEn: (j['loanNoteEn'] ?? '').toString(),
        verificationWarningAr: (j['verificationWarningAr'] ?? '').toString(),
        verificationWarningEn: (j['verificationWarningEn'] ?? '').toString(),
      );
}

class UniversityInfo {
  final String id;
  final String nameAr;
  final String nameEn;
  final String cityAr;
  final String cityEn;
  final String cityPace; // quiet | busy
  final String globalRank;
  final String localRank;
  final String rankSource;
  final String rankYear;
  final bool isSampleRanking;

  const UniversityInfo({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.cityAr,
    required this.cityEn,
    required this.cityPace,
    required this.globalRank,
    required this.localRank,
    required this.rankSource,
    required this.rankYear,
    required this.isSampleRanking,
  });

  factory UniversityInfo.fromJson(Map<String, dynamic> j) => UniversityInfo(
        id: (j['id'] ?? '').toString(),
        nameAr: (j['nameAr'] ?? '').toString(),
        nameEn: (j['nameEn'] ?? '').toString(),
        cityAr: (j['cityAr'] ?? '').toString(),
        cityEn: (j['cityEn'] ?? '').toString(),
        cityPace: (j['cityPace'] ?? 'quiet').toString(),
        globalRank: (j['globalRank'] ?? 'غير متوفر').toString(),
        localRank: (j['localRank'] ?? 'غير متوفر').toString(),
        rankSource: (j['rankSource'] ?? 'غير متوفر').toString(),
        rankYear: (j['rankYear'] ?? 'غير متوفر').toString(),
        isSampleRanking: j['isSampleRanking'] == true,
      );
}

class ProgramInfo {
  final String id;
  final String universityId;
  final String track;
  final String nameAr;
  final String nameEn;
  final String language; // Turkish | English
  final double minGrade;
  final String requirementsAr;
  final String requirementsEn;
  final int seatsSample;

  const ProgramInfo({
    required this.id,
    required this.universityId,
    required this.track,
    required this.nameAr,
    required this.nameEn,
    required this.language,
    required this.minGrade,
    required this.requirementsAr,
    required this.requirementsEn,
    required this.seatsSample,
  });

  factory ProgramInfo.fromJson(Map<String, dynamic> j) => ProgramInfo(
        id: (j['id'] ?? '').toString(),
        universityId: (j['universityId'] ?? '').toString(),
        track: (j['track'] ?? '').toString(),
        nameAr: (j['nameAr'] ?? '').toString(),
        nameEn: (j['nameEn'] ?? '').toString(),
        language: (j['language'] ?? 'Turkish').toString(),
        minGrade: (j['minGrade'] as num?)?.toDouble() ?? 70.0,
        requirementsAr: (j['requirementsAr'] ?? '').toString(),
        requirementsEn: (j['requirementsEn'] ?? '').toString(),
        seatsSample: (j['seatsSample'] as num?)?.toInt() ?? 10,
      );
}

class BankQuestion {
  final String id;
  final String category;
  final int difficulty;
  final String questionAr;
  final String questionEn;
  final List<String> optionsAr;
  final List<String> optionsEn;
  final int correctIndex;
  final String explanationAr;
  final String explanationEn;

  const BankQuestion({
    required this.id,
    required this.category,
    required this.difficulty,
    required this.questionAr,
    required this.questionEn,
    required this.optionsAr,
    required this.optionsEn,
    required this.correctIndex,
    required this.explanationAr,
    required this.explanationEn,
  });

  factory BankQuestion.fromJson(Map<String, dynamic> j) => BankQuestion(
        id: (j['id'] ?? '').toString(),
        category: (j['category'] ?? '').toString(),
        difficulty: (j['difficulty'] as num?)?.toInt() ?? 1,
        questionAr: (j['questionAr'] ?? '').toString(),
        questionEn: (j['questionEn'] ?? '').toString(),
        optionsAr: List<String>.from(j['optionsAr'] ?? []),
        optionsEn: List<String>.from(j['optionsEn'] ?? []),
        correctIndex: (j['correctIndex'] as num?)?.toInt() ?? 0,
        explanationAr: (j['explanationAr'] ?? '').toString(),
        explanationEn: (j['explanationEn'] ?? '').toString(),
      );
}

class SimulationConfig {
  final ConfigMetadata meta;
  final int defaultApplicantsCount;
  final int monteCarloRuns;
  final int defaultSeed;
  final double fileMean;
  final double fileStd;
  final double examMean;
  final double examStd;
  final double interviewMean;
  final double interviewStd;
  final double gradeMean;
  final double gradeStd;
  final double globalSeatScale;

  const SimulationConfig({
    required this.meta,
    required this.defaultApplicantsCount,
    required this.monteCarloRuns,
    required this.defaultSeed,
    required this.fileMean,
    required this.fileStd,
    required this.examMean,
    required this.examStd,
    required this.interviewMean,
    required this.interviewStd,
    required this.gradeMean,
    required this.gradeStd,
    required this.globalSeatScale,
  });

  factory SimulationConfig.fromJson(Map<String, dynamic> j) {
    final dist = (j['distribution'] as Map<String, dynamic>?) ?? {};
    return SimulationConfig(
      meta: ConfigMetadata.fromJson(j),
      defaultApplicantsCount: (j['defaultApplicantsCount'] as num?)?.toInt() ?? 1500,
      monteCarloRuns: (j['monteCarloRuns'] as num?)?.toInt() ?? 1000,
      defaultSeed: (j['defaultSeed'] as num?)?.toInt() ?? 20270110,
      fileMean: (dist['fileMean'] as num?)?.toDouble() ?? 64.0,
      fileStd: (dist['fileStd'] as num?)?.toDouble() ?? 14.5,
      examMean: (dist['examMean'] as num?)?.toDouble() ?? 62.0,
      examStd: (dist['examStd'] as num?)?.toDouble() ?? 16.0,
      interviewMean: (dist['interviewMean'] as num?)?.toDouble() ?? 68.0,
      interviewStd: (dist['interviewStd'] as num?)?.toDouble() ?? 13.0,
      gradeMean: (dist['gradeMean'] as num?)?.toDouble() ?? 87.5,
      gradeStd: (dist['gradeStd'] as num?)?.toDouble() ?? 7.5,
      globalSeatScale: (j['globalSeatScale'] as num?)?.toDouble() ?? 0.45,
    );
  }
}

class InterviewQuestionTemplate {
  final String id;
  final String category;
  final String questionAr;
  final String questionEn;
  final List<String> keywords;
  final String tipAr;

  const InterviewQuestionTemplate({
    required this.id,
    required this.category,
    required this.questionAr,
    required this.questionEn,
    required this.keywords,
    required this.tipAr,
  });

  factory InterviewQuestionTemplate.fromJson(Map<String, dynamic> j) => InterviewQuestionTemplate(
        id: (j['id'] ?? '').toString(),
        category: (j['category'] ?? 'general').toString(),
        questionAr: (j['questionAr'] ?? '').toString(),
        questionEn: (j['questionEn'] ?? '').toString(),
        keywords: List<String>.from(j['keywords'] ?? []),
        tipAr: (j['tipAr'] ?? '').toString(),
      );
}

class AppConfigBundle {
  final EligibilityRulesConfig eligibility;
  final ScholarshipDatesConfig dates;
  final ScoringWeightsConfig weights;
  final List<CountryInfo> countries;
  final List<JointProgramInfo> jointPrograms;
  final List<UniversityInfo> universities;
  final List<ProgramInfo> programs;
  final Map<String, List<String>> compatibilityGroups;
  final Map<String, Map<String, String>> trackLabels;
  final List<BankQuestion> questionBank;
  final SimulationConfig simulation;
  final List<InterviewQuestionTemplate> interviewQuestions;

  const AppConfigBundle({
    required this.eligibility,
    required this.dates,
    required this.weights,
    required this.countries,
    required this.jointPrograms,
    required this.universities,
    required this.programs,
    required this.compatibilityGroups,
    required this.trackLabels,
    required this.questionBank,
    required this.simulation,
    required this.interviewQuestions,
  });

  UniversityInfo? universityById(String id) {
    for (final u in universities) {
      if (u.id == id) return u;
    }
    return null;
  }

  ProgramInfo? programById(String id) {
    for (final p in programs) {
      if (p.id == id) return p;
    }
    return null;
  }

  CountryInfo? countryByCode(String code) {
    for (final c in countries) {
      if (c.code == code) return c;
    }
    return null;
  }

  String trackLabel(String track, bool isAr) {
    final m = trackLabels[track];
    if (m == null) return track;
    return isAr ? (m['ar'] ?? track) : (m['en'] ?? track);
  }
}

// --- Application Draft Items ---

class LanguageEntry {
  String language;
  String reading;
  String writing;
  String speaking;
  String listening;
  String certificate;
  String certificateScore;

  LanguageEntry({
    this.language = '',
    this.reading = 'B1',
    this.writing = 'B1',
    this.speaking = 'B1',
    this.listening = 'B1',
    this.certificate = '',
    this.certificateScore = '',
  });

  Map<String, dynamic> toJson() => {
        'language': language,
        'reading': reading,
        'writing': writing,
        'speaking': speaking,
        'listening': listening,
        'certificate': certificate,
        'certificateScore': certificateScore,
      };

  factory LanguageEntry.fromJson(Map<String, dynamic> j) => LanguageEntry(
        language: (j['language'] ?? '').toString(),
        reading: (j['reading'] ?? 'B1').toString(),
        writing: (j['writing'] ?? 'B1').toString(),
        speaking: (j['speaking'] ?? 'B1').toString(),
        listening: (j['listening'] ?? 'B1').toString(),
        certificate: (j['certificate'] ?? '').toString(),
        certificateScore: (j['certificateScore'] ?? '').toString(),
      );
}

class ExperienceEntry {
  String country;
  String organization;
  String role;
  bool isCurrent;
  String startDate;
  String endDate;
  String description;
  String attachmentPath;

  ExperienceEntry({
    this.country = '',
    this.organization = '',
    this.role = '',
    this.isCurrent = false,
    this.startDate = '',
    this.endDate = '',
    this.description = '',
    this.attachmentPath = '',
  });

  Map<String, dynamic> toJson() => {
        'country': country,
        'organization': organization,
        'role': role,
        'isCurrent': isCurrent,
        'startDate': startDate,
        'endDate': endDate,
        'description': description,
        'attachmentPath': attachmentPath,
      };

  factory ExperienceEntry.fromJson(Map<String, dynamic> j) => ExperienceEntry(
        country: (j['country'] ?? '').toString(),
        organization: (j['organization'] ?? '').toString(),
        role: (j['role'] ?? '').toString(),
        isCurrent: j['isCurrent'] == true,
        startDate: (j['startDate'] ?? '').toString(),
        endDate: (j['endDate'] ?? '').toString(),
        description: (j['description'] ?? '').toString(),
        attachmentPath: (j['attachmentPath'] ?? '').toString(),
      );
}

class InternationalTestEntry {
  String testName; // SAT, IELTS, TOEFL, ACT, YÖS, Other
  String score;
  String maxScore;
  String date;
  String attachmentPath;

  InternationalTestEntry({
    this.testName = 'SAT',
    this.score = '',
    this.maxScore = '1600',
    this.date = '',
    this.attachmentPath = '',
  });

  Map<String, dynamic> toJson() => {
        'testName': testName,
        'score': score,
        'maxScore': maxScore,
        'date': date,
        'attachmentPath': attachmentPath,
      };

  factory InternationalTestEntry.fromJson(Map<String, dynamic> j) => InternationalTestEntry(
        testName: (j['testName'] ?? 'SAT').toString(),
        score: (j['score'] ?? '').toString(),
        maxScore: (j['maxScore'] ?? '1600').toString(),
        date: (j['date'] ?? '').toString(),
        attachmentPath: (j['attachmentPath'] ?? '').toString(),
      );
}

class ActivityEntry {
  String id;
  String type; // course | volunteer | award | project | certificate | grant
  String title;
  String organization;
  String role;
  String date;
  int hours;
  String attachmentPath;
  bool relatedToTargetMajor;
  int depthLevel; // 0..2

  ActivityEntry({
    required this.id,
    this.type = 'project',
    this.title = '',
    this.organization = '',
    this.role = '',
    this.date = '',
    this.hours = 0,
    this.attachmentPath = '',
    this.relatedToTargetMajor = true,
    this.depthLevel = 1,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'title': title,
        'organization': organization,
        'role': role,
        'date': date,
        'hours': hours,
        'attachmentPath': attachmentPath,
        'relatedToTargetMajor': relatedToTargetMajor,
        'depthLevel': depthLevel,
      };

  factory ActivityEntry.fromJson(Map<String, dynamic> j) => ActivityEntry(
        id: (j['id'] ?? '').toString(),
        type: (j['type'] ?? 'project').toString(),
        title: (j['title'] ?? '').toString(),
        organization: (j['organization'] ?? '').toString(),
        role: (j['role'] ?? '').toString(),
        date: (j['date'] ?? '').toString(),
        hours: (j['hours'] as num?)?.toInt() ?? 0,
        attachmentPath: (j['attachmentPath'] ?? '').toString(),
        relatedToTargetMajor: j['relatedToTargetMajor'] != false,
        depthLevel: (j['depthLevel'] as num?)?.toInt() ?? 1,
      );
}

class RecommendationLetter {
  String id;
  String authorName;
  String jobTitle;
  String institution;
  String contact; // email or phone (optional sensitive)
  String relationship;
  String knownDuration;
  String date;
  List<String> pagePaths;
  bool hasSignatureAndContact;
  bool hasConcreteExamples;
  bool knowsStudentWell;
  bool relevantToMajor;

  RecommendationLetter({
    required this.id,
    this.authorName = '',
    this.jobTitle = '',
    this.institution = '',
    this.contact = '',
    this.relationship = '',
    this.knownDuration = '',
    this.date = '',
    List<String>? pagePaths,
    this.hasSignatureAndContact = true,
    this.hasConcreteExamples = true,
    this.knowsStudentWell = true,
    this.relevantToMajor = true,
  }) : pagePaths = pagePaths ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorName': authorName,
        'jobTitle': jobTitle,
        'institution': institution,
        'contact': contact,
        'relationship': relationship,
        'knownDuration': knownDuration,
        'date': date,
        'pagePaths': pagePaths,
        'hasSignatureAndContact': hasSignatureAndContact,
        'hasConcreteExamples': hasConcreteExamples,
        'knowsStudentWell': knowsStudentWell,
        'relevantToMajor': relevantToMajor,
      };

  factory RecommendationLetter.fromJson(Map<String, dynamic> j) => RecommendationLetter(
        id: (j['id'] ?? '').toString(),
        authorName: (j['authorName'] ?? '').toString(),
        jobTitle: (j['jobTitle'] ?? '').toString(),
        institution: (j['institution'] ?? '').toString(),
        contact: (j['contact'] ?? '').toString(),
        relationship: (j['relationship'] ?? '').toString(),
        knownDuration: (j['knownDuration'] ?? '').toString(),
        date: (j['date'] ?? '').toString(),
        pagePaths: List<String>.from(j['pagePaths'] ?? []),
        hasSignatureAndContact: j['hasSignatureAndContact'] != false,
        hasConcreteExamples: j['hasConcreteExamples'] != false,
        knowsStudentWell: j['knowsStudentWell'] != false,
        relevantToMajor: j['relevantToMajor'] != false,
      );
}

class DocumentRecord {
  String id;
  String slot; // id_doc | photo | diploma | enrollment | transcript | test | language | activity
  String fileName;
  String filePath;
  String extension;
  int sizeBytes;
  String ocrText;
  double ocrConfidence; // 0..100
  String ocrStatus; // matched | mismatch | needs_review | not_scanned | invalid
  String ocrNote;
  DateTime uploadedAt;

  DocumentRecord({
    required this.id,
    required this.slot,
    required this.fileName,
    required this.filePath,
    required this.extension,
    required this.sizeBytes,
    this.ocrText = '',
    this.ocrConfidence = 0,
    this.ocrStatus = 'not_scanned',
    this.ocrNote = '',
    DateTime? uploadedAt,
  }) : uploadedAt = uploadedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'slot': slot,
        'fileName': fileName,
        'filePath': filePath,
        'extension': extension,
        'sizeBytes': sizeBytes,
        'ocrText': ocrText,
        'ocrConfidence': ocrConfidence,
        'ocrStatus': ocrStatus,
        'ocrNote': ocrNote,
        'uploadedAt': uploadedAt.toIso8601String(),
      };

  factory DocumentRecord.fromJson(Map<String, dynamic> j) => DocumentRecord(
        id: (j['id'] ?? '').toString(),
        slot: (j['slot'] ?? '').toString(),
        fileName: (j['fileName'] ?? '').toString(),
        filePath: (j['filePath'] ?? '').toString(),
        extension: (j['extension'] ?? '').toString(),
        sizeBytes: (j['sizeBytes'] as num?)?.toInt() ?? 0,
        ocrText: (j['ocrText'] ?? '').toString(),
        ocrConfidence: (j['ocrConfidence'] as num?)?.toDouble() ?? 0,
        ocrStatus: (j['ocrStatus'] ?? 'not_scanned').toString(),
        ocrNote: (j['ocrNote'] ?? '').toString(),
        uploadedAt: DateTime.tryParse(j['uploadedAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

class ApplicationDraft {
  // Meta & lifecycle
  bool termsAccepted;
  bool personalDataLocked;
  bool isSubmitted;
  String applicationNumber;
  int timelineStage; // 0 draft, 1 submitted, 2 screened, 3 exam, 4 interview, 5 final
  DateTime updatedAt;

  // Section 5: Personal (sensitive fields optional & NEVER scored/sent/logged)
  String photoPath;
  String firstName;
  String middleName;
  String lastName;
  String gender; // male | female
  String maritalStatus; // single | married
  String birthDate; // yyyy-MM-dd
  String nationalityCode;
  bool isFormerTurkishCitizen;
  String secondNationalityCode;
  String birthCountry;
  String birthCity;
  String idType; // passport | national_id
  String idNumber; // SENSITIVE
  String idAttachmentPath;
  String religion; // SENSITIVE optional
  String ethnicity; // SENSITIVE optional
  String disability; // SENSITIVE optional ("لا يوجد")

  // Section 6: Family
  String motherFirstName;
  String motherLastName;
  bool motherAlive;
  bool motherWorking;
  String motherEmployer;
  String motherTitle;
  String fatherFirstName;
  String fatherLastName;
  bool fatherAlive;
  bool fatherWorking;
  String fatherEmployer;
  String fatherTitle;
  int siblingsCount;
  String parentsMaritalStatus;
  String familyIncome; // SENSITIVE optional

  // Section 7: Contact (SENSITIVE)
  String contactCountry;
  String contactCity;
  String postalCode;
  String landline;
  String mobile;
  String street;
  String building;
  String apartment;
  String permanentAddress;
  String residencyDuration;
  String socialMedia;

  // Section 8: Education
  String schoolCountry;
  String schoolCity;
  String schoolName;
  String schoolType; // general | azhar | industrial | commercial | agricultural | other
  String schoolTrack; // scientific | literary | vocational | other
  bool isGraduated;
  String eduStartDate;
  String eduEndDate; // expected if final year
  String gradeType; // percent | gpa4 | out_of_20 | out_of_410
  double gradeValue;
  double gradeMax;
  double gradePercent;
  String diplomaPath;
  String transcriptPath;
  String enrollmentProofPath;
  String academicAchievements;
  bool currentlyEnrolledTurkishUniSameLevel;
  String currentUniDetails;

  // Section 9: Languages
  String nativeLanguage;
  String turkishLevel; // none | A1 | A2 | B1 | B2 | C1
  List<LanguageEntry> otherLanguages;

  // Section 10: Experience
  List<ExperienceEntry> experiences;

  // Section 11: International Tests
  List<InternationalTestEntry> internationalTests;

  // Section 12: Activities
  List<ActivityEntry> activities;

  // Section 13: Türkiye Experience
  bool visitedTurkey;
  bool livedInTurkey;
  String turkeyVisitReason;
  String howHeardAboutScholarship;
  bool previousScholarship;
  bool hasPortalOrAlumniAccount;
  bool hasRelativesInTurkey;
  String turkeyNotes;

  // Section 15: Preferences (max 12)
  List<String> preferenceProgramIds;
  bool acceptAlternativeMajor;
  String targetMajorTrack;

  // Section 16: Letter of Intent (in-app text ONLY, max 3000)
  String letterOfIntent;
  String letterNotes;

  // Section 17: Recommendations (0..20 paper letters)
  List<RecommendationLetter> recommendations;

  // Section 18: Documents
  List<DocumentRecord> documents;

  // Section 19: Interview location
  String interviewCountryCode;
  String interviewCity;

  // Section 20: Joint programs
  List<String> selectedJointProgramIds;

  // Section 21: Final declaration
  bool finalDeclarationAccepted;

  // Simulator scores persisted in draft
  double? latestExamScore;
  Map<String, double> examWeakAreas;
  double? latestInterviewScore;
  Map<String, double> interviewBreakdown;
  String interviewTranscriptSummary;

  ApplicationDraft({
    this.termsAccepted = false,
    this.personalDataLocked = false,
    this.isSubmitted = false,
    this.applicationNumber = '',
    this.timelineStage = 0,
    DateTime? updatedAt,
    this.photoPath = '',
    this.firstName = '',
    this.middleName = '',
    this.lastName = '',
    this.gender = 'male',
    this.maritalStatus = 'single',
    this.birthDate = '',
    this.nationalityCode = 'EG',
    this.isFormerTurkishCitizen = false,
    this.secondNationalityCode = '',
    this.birthCountry = '',
    this.birthCity = '',
    this.idType = 'passport',
    this.idNumber = '',
    this.idAttachmentPath = '',
    this.religion = '',
    this.ethnicity = '',
    this.disability = 'لا يوجد',
    this.motherFirstName = '',
    this.motherLastName = '',
    this.motherAlive = true,
    this.motherWorking = false,
    this.motherEmployer = '',
    this.motherTitle = '',
    this.fatherFirstName = '',
    this.fatherLastName = '',
    this.fatherAlive = true,
    this.fatherWorking = true,
    this.fatherEmployer = '',
    this.fatherTitle = '',
    this.siblingsCount = 2,
    this.parentsMaritalStatus = 'married',
    this.familyIncome = '',
    this.contactCountry = 'EG',
    this.contactCity = '',
    this.postalCode = '',
    this.landline = '',
    this.mobile = '',
    this.street = '',
    this.building = '',
    this.apartment = '',
    this.permanentAddress = '',
    this.residencyDuration = '',
    this.socialMedia = '',
    this.schoolCountry = 'EG',
    this.schoolCity = '',
    this.schoolName = '',
    this.schoolType = 'general',
    this.schoolTrack = 'scientific',
    this.isGraduated = true,
    this.eduStartDate = '',
    this.eduEndDate = '',
    this.gradeType = 'percent',
    this.gradeValue = 0,
    this.gradeMax = 100,
    this.gradePercent = 0,
    this.diplomaPath = '',
    this.transcriptPath = '',
    this.enrollmentProofPath = '',
    this.academicAchievements = '',
    this.currentlyEnrolledTurkishUniSameLevel = false,
    this.currentUniDetails = '',
    this.nativeLanguage = 'العربية',
    this.turkishLevel = 'none',
    List<LanguageEntry>? otherLanguages,
    List<ExperienceEntry>? experiences,
    List<InternationalTestEntry>? internationalTests,
    List<ActivityEntry>? activities,
    this.visitedTurkey = false,
    this.livedInTurkey = false,
    this.turkeyVisitReason = '',
    this.howHeardAboutScholarship = '',
    this.previousScholarship = false,
    this.hasPortalOrAlumniAccount = false,
    this.hasRelativesInTurkey = false,
    this.turkeyNotes = '',
    List<String>? preferenceProgramIds,
    this.acceptAlternativeMajor = true,
    this.targetMajorTrack = 'computer_engineering',
    this.letterOfIntent = '',
    this.letterNotes = '',
    List<RecommendationLetter>? recommendations,
    List<DocumentRecord>? documents,
    this.interviewCountryCode = 'EG',
    this.interviewCity = 'القاهرة',
    List<String>? selectedJointProgramIds,
    this.finalDeclarationAccepted = false,
    this.latestExamScore,
    Map<String, double>? examWeakAreas,
    this.latestInterviewScore,
    Map<String, double>? interviewBreakdown,
    this.interviewTranscriptSummary = '',
  })  : updatedAt = updatedAt ?? DateTime.now(),
        otherLanguages = otherLanguages ?? [],
        experiences = experiences ?? [],
        internationalTests = internationalTests ?? [],
        activities = activities ?? [],
        preferenceProgramIds = preferenceProgramIds ?? [],
        recommendations = recommendations ?? [],
        documents = documents ?? [],
        selectedJointProgramIds = selectedJointProgramIds ?? [],
        examWeakAreas = examWeakAreas ?? {},
        interviewBreakdown = interviewBreakdown ?? {};

  String get fullName =>
      [firstName, middleName, lastName].where((s) => s.trim().isNotEmpty).join(' ');

  List<String> get knownNames =>
      [firstName, middleName, lastName, motherFirstName, fatherFirstName]
          .where((s) => s.trim().length >= 2)
          .toList();

  double computeGradePercent() {
    if (gradeMax <= 0) return gradePercent.clamp(0, 100);
    return ((gradeValue / gradeMax) * 100.0).clamp(0.0, 100.0);
  }

  Map<String, dynamic> toJson() => {
        'termsAccepted': termsAccepted,
        'personalDataLocked': personalDataLocked,
        'isSubmitted': isSubmitted,
        'applicationNumber': applicationNumber,
        'timelineStage': timelineStage,
        'updatedAt': updatedAt.toIso8601String(),
        'photoPath': photoPath,
        'firstName': firstName,
        'middleName': middleName,
        'lastName': lastName,
        'gender': gender,
        'maritalStatus': maritalStatus,
        'birthDate': birthDate,
        'nationalityCode': nationalityCode,
        'isFormerTurkishCitizen': isFormerTurkishCitizen,
        'secondNationalityCode': secondNationalityCode,
        'birthCountry': birthCountry,
        'birthCity': birthCity,
        'idType': idType,
        'idNumber': idNumber,
        'idAttachmentPath': idAttachmentPath,
        'religion': religion,
        'ethnicity': ethnicity,
        'disability': disability,
        'motherFirstName': motherFirstName,
        'motherLastName': motherLastName,
        'motherAlive': motherAlive,
        'motherWorking': motherWorking,
        'motherEmployer': motherEmployer,
        'motherTitle': motherTitle,
        'fatherFirstName': fatherFirstName,
        'fatherLastName': fatherLastName,
        'fatherAlive': fatherAlive,
        'fatherWorking': fatherWorking,
        'fatherEmployer': fatherEmployer,
        'fatherTitle': fatherTitle,
        'siblingsCount': siblingsCount,
        'parentsMaritalStatus': parentsMaritalStatus,
        'familyIncome': familyIncome,
        'contactCountry': contactCountry,
        'contactCity': contactCity,
        'postalCode': postalCode,
        'landline': landline,
        'mobile': mobile,
        'street': street,
        'building': building,
        'apartment': apartment,
        'permanentAddress': permanentAddress,
        'residencyDuration': residencyDuration,
        'socialMedia': socialMedia,
        'schoolCountry': schoolCountry,
        'schoolCity': schoolCity,
        'schoolName': schoolName,
        'schoolType': schoolType,
        'schoolTrack': schoolTrack,
        'isGraduated': isGraduated,
        'eduStartDate': eduStartDate,
        'eduEndDate': eduEndDate,
        'gradeType': gradeType,
        'gradeValue': gradeValue,
        'gradeMax': gradeMax,
        'gradePercent': gradePercent,
        'diplomaPath': diplomaPath,
        'transcriptPath': transcriptPath,
        'enrollmentProofPath': enrollmentProofPath,
        'academicAchievements': academicAchievements,
        'currentlyEnrolledTurkishUniSameLevel': currentlyEnrolledTurkishUniSameLevel,
        'currentUniDetails': currentUniDetails,
        'nativeLanguage': nativeLanguage,
        'turkishLevel': turkishLevel,
        'otherLanguages': otherLanguages.map((e) => e.toJson()).toList(),
        'experiences': experiences.map((e) => e.toJson()).toList(),
        'internationalTests': internationalTests.map((e) => e.toJson()).toList(),
        'activities': activities.map((e) => e.toJson()).toList(),
        'visitedTurkey': visitedTurkey,
        'livedInTurkey': livedInTurkey,
        'turkeyVisitReason': turkeyVisitReason,
        'howHeardAboutScholarship': howHeardAboutScholarship,
        'previousScholarship': previousScholarship,
        'hasPortalOrAlumniAccount': hasPortalOrAlumniAccount,
        'hasRelativesInTurkey': hasRelativesInTurkey,
        'turkeyNotes': turkeyNotes,
        'preferenceProgramIds': preferenceProgramIds,
        'acceptAlternativeMajor': acceptAlternativeMajor,
        'targetMajorTrack': targetMajorTrack,
        'letterOfIntent': letterOfIntent,
        'letterNotes': letterNotes,
        'recommendations': recommendations.map((e) => e.toJson()).toList(),
        'documents': documents.map((e) => e.toJson()).toList(),
        'interviewCountryCode': interviewCountryCode,
        'interviewCity': interviewCity,
        'selectedJointProgramIds': selectedJointProgramIds,
        'finalDeclarationAccepted': finalDeclarationAccepted,
        'latestExamScore': latestExamScore,
        'examWeakAreas': examWeakAreas,
        'latestInterviewScore': latestInterviewScore,
        'interviewBreakdown': interviewBreakdown,
        'interviewTranscriptSummary': interviewTranscriptSummary,
      };

  factory ApplicationDraft.fromJson(Map<String, dynamic> j) => ApplicationDraft(
        termsAccepted: j['termsAccepted'] == true,
        personalDataLocked: j['personalDataLocked'] == true,
        isSubmitted: j['isSubmitted'] == true,
        applicationNumber: (j['applicationNumber'] ?? '').toString(),
        timelineStage: (j['timelineStage'] as num?)?.toInt() ?? 0,
        updatedAt: DateTime.tryParse(j['updatedAt']?.toString() ?? '') ?? DateTime.now(),
        photoPath: (j['photoPath'] ?? '').toString(),
        firstName: (j['firstName'] ?? '').toString(),
        middleName: (j['middleName'] ?? '').toString(),
        lastName: (j['lastName'] ?? '').toString(),
        gender: (j['gender'] ?? 'male').toString(),
        maritalStatus: (j['maritalStatus'] ?? 'single').toString(),
        birthDate: (j['birthDate'] ?? '').toString(),
        nationalityCode: (j['nationalityCode'] ?? 'EG').toString(),
        isFormerTurkishCitizen: j['isFormerTurkishCitizen'] == true,
        secondNationalityCode: (j['secondNationalityCode'] ?? '').toString(),
        birthCountry: (j['birthCountry'] ?? '').toString(),
        birthCity: (j['birthCity'] ?? '').toString(),
        idType: (j['idType'] ?? 'passport').toString(),
        idNumber: (j['idNumber'] ?? '').toString(),
        idAttachmentPath: (j['idAttachmentPath'] ?? '').toString(),
        religion: (j['religion'] ?? '').toString(),
        ethnicity: (j['ethnicity'] ?? '').toString(),
        disability: (j['disability'] ?? 'لا يوجد').toString(),
        motherFirstName: (j['motherFirstName'] ?? '').toString(),
        motherLastName: (j['motherLastName'] ?? '').toString(),
        motherAlive: j['motherAlive'] != false,
        motherWorking: j['motherWorking'] == true,
        motherEmployer: (j['motherEmployer'] ?? '').toString(),
        motherTitle: (j['motherTitle'] ?? '').toString(),
        fatherFirstName: (j['fatherFirstName'] ?? '').toString(),
        fatherLastName: (j['fatherLastName'] ?? '').toString(),
        fatherAlive: j['fatherAlive'] != false,
        fatherWorking: j['fatherWorking'] != false,
        fatherEmployer: (j['fatherEmployer'] ?? '').toString(),
        fatherTitle: (j['fatherTitle'] ?? '').toString(),
        siblingsCount: (j['siblingsCount'] as num?)?.toInt() ?? 0,
        parentsMaritalStatus: (j['parentsMaritalStatus'] ?? 'married').toString(),
        familyIncome: (j['familyIncome'] ?? '').toString(),
        contactCountry: (j['contactCountry'] ?? 'EG').toString(),
        contactCity: (j['contactCity'] ?? '').toString(),
        postalCode: (j['postalCode'] ?? '').toString(),
        landline: (j['landline'] ?? '').toString(),
        mobile: (j['mobile'] ?? '').toString(),
        street: (j['street'] ?? '').toString(),
        building: (j['building'] ?? '').toString(),
        apartment: (j['apartment'] ?? '').toString(),
        permanentAddress: (j['permanentAddress'] ?? '').toString(),
        residencyDuration: (j['residencyDuration'] ?? '').toString(),
        socialMedia: (j['socialMedia'] ?? '').toString(),
        schoolCountry: (j['schoolCountry'] ?? 'EG').toString(),
        schoolCity: (j['schoolCity'] ?? '').toString(),
        schoolName: (j['schoolName'] ?? '').toString(),
        schoolType: (j['schoolType'] ?? 'general').toString(),
        schoolTrack: (j['schoolTrack'] ?? 'scientific').toString(),
        isGraduated: j['isGraduated'] != false,
        eduStartDate: (j['eduStartDate'] ?? '').toString(),
        eduEndDate: (j['eduEndDate'] ?? '').toString(),
        gradeType: (j['gradeType'] ?? 'percent').toString(),
        gradeValue: (j['gradeValue'] as num?)?.toDouble() ?? 0,
        gradeMax: (j['gradeMax'] as num?)?.toDouble() ?? 100,
        gradePercent: (j['gradePercent'] as num?)?.toDouble() ?? 0,
        diplomaPath: (j['diplomaPath'] ?? '').toString(),
        transcriptPath: (j['transcriptPath'] ?? '').toString(),
        enrollmentProofPath: (j['enrollmentProofPath'] ?? '').toString(),
        academicAchievements: (j['academicAchievements'] ?? '').toString(),
        currentlyEnrolledTurkishUniSameLevel: j['currentlyEnrolledTurkishUniSameLevel'] == true,
        currentUniDetails: (j['currentUniDetails'] ?? '').toString(),
        nativeLanguage: (j['nativeLanguage'] ?? 'العربية').toString(),
        turkishLevel: (j['turkishLevel'] ?? 'none').toString(),
        otherLanguages: ((j['otherLanguages'] as List?) ?? [])
            .map((e) => LanguageEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        experiences: ((j['experiences'] as List?) ?? [])
            .map((e) => ExperienceEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        internationalTests: ((j['internationalTests'] as List?) ?? [])
            .map((e) => InternationalTestEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        activities: ((j['activities'] as List?) ?? [])
            .map((e) => ActivityEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        visitedTurkey: j['visitedTurkey'] == true,
        livedInTurkey: j['livedInTurkey'] == true,
        turkeyVisitReason: (j['turkeyVisitReason'] ?? '').toString(),
        howHeardAboutScholarship: (j['howHeardAboutScholarship'] ?? '').toString(),
        previousScholarship: j['previousScholarship'] == true,
        hasPortalOrAlumniAccount: j['hasPortalOrAlumniAccount'] == true,
        hasRelativesInTurkey: j['hasRelativesInTurkey'] == true,
        turkeyNotes: (j['turkeyNotes'] ?? '').toString(),
        preferenceProgramIds: List<String>.from(j['preferenceProgramIds'] ?? []),
        acceptAlternativeMajor: j['acceptAlternativeMajor'] != false,
        targetMajorTrack: (j['targetMajorTrack'] ?? 'computer_engineering').toString(),
        letterOfIntent: (j['letterOfIntent'] ?? '').toString(),
        letterNotes: (j['letterNotes'] ?? '').toString(),
        recommendations: ((j['recommendations'] as List?) ?? [])
            .map((e) => RecommendationLetter.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        documents: ((j['documents'] as List?) ?? [])
            .map((e) => DocumentRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        interviewCountryCode: (j['interviewCountryCode'] ?? 'EG').toString(),
        interviewCity: (j['interviewCity'] ?? 'القاهرة').toString(),
        selectedJointProgramIds: List<String>.from(j['selectedJointProgramIds'] ?? []),
        finalDeclarationAccepted: j['finalDeclarationAccepted'] == true,
        latestExamScore: (j['latestExamScore'] as num?)?.toDouble(),
        examWeakAreas: ((j['examWeakAreas'] as Map?) ?? {})
            .map((k, v) => MapEntry(k.toString(), (v as num).toDouble())),
        latestInterviewScore: (j['latestInterviewScore'] as num?)?.toDouble(),
        interviewBreakdown: ((j['interviewBreakdown'] as Map?) ?? {})
            .map((k, v) => MapEntry(k.toString(), (v as num).toDouble())),
        interviewTranscriptSummary: (j['interviewTranscriptSummary'] ?? '').toString(),
      );

  ApplicationDraft copy() => ApplicationDraft.fromJson(jsonDecode(jsonEncode(toJson())));
}
