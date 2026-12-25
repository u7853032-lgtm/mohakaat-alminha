import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../core/constants.dart';
import '../models/app_models.dart';
import 'eligibility_engine.dart';
import 'scoring_engine.dart';
import 'simulation_engine.dart';

class PdfService {
  static Future<(pw.Font, pw.Font)> _loadArabicFonts() async {
    final regBytes = await rootBundle.load('assets/fonts/Tajawal-Regular.ttf');
    final boldBytes = await rootBundle.load('assets/fonts/Tajawal-Bold.ttf');
    return (pw.Font.ttf(regBytes), pw.Font.ttf(boldBytes));
  }

  /// Generates an Arabic RTL PDF application summary stamped with a "تدريبي" watermark.
  static Future<Uint8List> buildApplicationPdf({
    required ApplicationDraft draft,
    required AppConfigBundle config,
    required EligibilityResult eligibility,
    required FileScoreBreakdown breakdown,
  }) async {
    final (fontReg, fontBold) = await _loadArabicFonts();
    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: fontReg, bold: fontBold),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        margin: const pw.EdgeInsets.all(28),
        build: (ctx) => [
          _watermarkBanner(fontBold),
          pw.SizedBox(height: 12),
          pw.Text(
            'ملخص طلب محاكاة المنحة التركية (بكالوريوس)',
            style: pw.TextStyle(font: fontBold, fontSize: 18, color: PdfColors.teal900),
          ),
          pw.Text(
            'رقم الطلب التدريبي الوهمي: ${draft.applicationNumber.isEmpty ? "SIM-DRAFT" : draft.applicationNumber}',
            style: pw.TextStyle(font: fontReg, fontSize: 11, color: PdfColors.grey700),
          ),
          pw.Divider(),
          _kv('الاسم الكامل', draft.fullName.isEmpty ? 'غير مدخل' : draft.fullName, fontBold, fontReg),
          _kv('الجنسية', config.countryByCode(draft.nationalityCode)?.nameAr ?? draft.nationalityCode, fontBold, fontReg),
          _kv('تاريخ الميلاد', draft.birthDate, fontBold, fontReg),
          _kv('حالة الأهلية', eligibility.statusLabel(true), fontBold, fontReg),
          _kv('المعدل المئوي', '${draft.computeGradePercent().toStringAsFixed(1)}%', fontBold, fontReg),
          _kv('المدرسة / النوع', '${draft.schoolName} (${draft.schoolType})', fontBold, fontReg),
          _kv('مكان المقابلة المفضل', '${config.countryByCode(draft.interviewCountryCode)?.nameAr ?? draft.interviewCountryCode} - ${draft.interviewCity}', fontBold, fontReg),
          pw.SizedBox(height: 10),
          pw.Text('ملخص التقييم التدريبي للملف (${breakdown.totalFileScore.toStringAsFixed(1)} / 100)',
              style: pw.TextStyle(font: fontBold, fontSize: 14, color: PdfColors.teal800)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['الدرجة', 'الوزن', 'المعيار'],
            data: [
              [breakdown.gradesScore.toStringAsFixed(1), '35', 'الدرجات'],
              [breakdown.activitiesScore.toStringAsFixed(1), '15', 'الأنشطة الموثقة'],
              [breakdown.letterScore.toStringAsFixed(1), '25', 'خطاب النية'],
              [breakdown.coherenceScore.toStringAsFixed(1), '15', 'تناسق الرغبات'],
              [breakdown.goalClarityScore.toStringAsFixed(1), '10', 'وضوح الأهداف'],
            ],
            headerStyle: pw.TextStyle(font: fontBold, fontSize: 10, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal800),
            cellStyle: pw.TextStyle(font: fontReg, fontSize: 10),
            cellAlignment: pw.Alignment.center,
          ),
          pw.SizedBox(height: 12),
          pw.Text('الرغبات المختارة (${draft.preferenceProgramIds.length}/12)',
              style: pw.TextStyle(font: fontBold, fontSize: 14, color: PdfColors.teal800)),
          ...draft.preferenceProgramIds.asMap().entries.map((e) {
            final p = config.programById(e.value);
            final u = p == null ? null : config.universityById(p.universityId);
            return pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 2),
              child: pw.Text(
                '${e.key + 1}. ${p?.nameAr ?? e.value} — ${u?.nameAr ?? ""} (${p?.language ?? ""})',
                style: pw.TextStyle(font: fontReg, fontSize: 10),
              ),
            );
          }),
          pw.SizedBox(height: 12),
          pw.Text('خطاب النية (${draft.letterOfIntent.length}/3000 حرف)',
              style: pw.TextStyle(font: fontBold, fontSize: 14, color: PdfColors.teal800)),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Text(
              draft.letterOfIntent.isEmpty ? 'لم يُكتب بعد.' : draft.letterOfIntent,
              style: pw.TextStyle(font: fontReg, fontSize: 10),
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            'ملاحظة خصوصية: لم يتم تضمين البيانات الحساسة الاختيارية (الديانة، العرق، الإعاقة، الدخل، رقم الهوية) في هذا التقرير.',
            style: pw.TextStyle(font: fontReg, fontSize: 9, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            AppConstants.disclaimerBannerAr,
            style: pw.TextStyle(font: fontBold, fontSize: 10, color: PdfColors.red800),
          ),
        ],
      ),
    );
    return pdf.save();
  }

  /// Generates final Monte Carlo Simulation Result PDF.
  static Future<Uint8List> buildSimulationReportPdf({
    required ApplicationDraft draft,
    required MonteCarloReport report,
  }) async {
    final (fontReg, fontBold) = await _loadArabicFonts();
    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: fontReg, bold: fontBold),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        margin: const pw.EdgeInsets.all(28),
        build: (ctx) => [
          _watermarkBanner(fontBold),
          pw.SizedBox(height: 12),
          pw.Text(
            'تقرير النتيجة النهائي — محاكاة مونت كارلو (${report.runs} جولة)',
            style: pw.TextStyle(font: fontBold, fontSize: 17, color: PdfColors.teal900),
          ),
          pw.Text(
            'رقم الطلب التدريبي: ${draft.applicationNumber.isEmpty ? "SIM-DRAFT" : draft.applicationNumber}',
            style: pw.TextStyle(font: fontReg, fontSize: 11, color: PdfColors.grey700),
          ),
          pw.Divider(),
          _kv('نسبة القبول في المحاكاة', '${report.acceptancePct.toStringAsFixed(1)}%', fontBold, fontReg),
          _kv('نسبة الرفض في المحاكاة', '${report.rejectionPct.toStringAsFixed(1)}%', fontBold, fontReg),
          _kv('نسبة الدعوة للمقابلة', '${report.interviewInvitePct.toStringAsFixed(1)}%', fontBold, fontReg),
          _kv('الترتيب المئيني', '${report.percentileRank.toStringAsFixed(1)}%', fontBold, fontReg),
          _kv('الدرجة النهائية (40/30/30)', '${report.userFinalScore.toStringAsFixed(1)} / 100', fontBold, fontReg),
          pw.SizedBox(height: 8),
          pw.Text(
            AppConstants.simulationDisclaimerAr,
            style: pw.TextStyle(font: fontBold, fontSize: 9, color: PdfColors.orange900),
          ),
          pw.SizedBox(height: 12),
          pw.Text('مقارنتك بالمتقدمين والمقبولين (وهميين)',
              style: pw.TextStyle(font: fontBold, fontSize: 13, color: PdfColors.teal800)),
          pw.TableHelper.fromTextArray(
            headers: ['متوسط المقبولين', 'متوسط الكل', 'درجتك', 'المعيار'],
            data: [
              [report.avgFileAdmitted.toStringAsFixed(1), report.avgFileAll.toStringAsFixed(1), report.userFileScore.toStringAsFixed(1), 'الملف (40%)'],
              [report.avgExamAdmitted.toStringAsFixed(1), report.avgExamAll.toStringAsFixed(1), report.userExamScore.toStringAsFixed(1), 'الاختبار (30%)'],
              [report.avgInterviewAdmitted.toStringAsFixed(1), report.avgInterviewAll.toStringAsFixed(1), report.userInterviewScore.toStringAsFixed(1), 'المقابلة (30%)'],
            ],
            headerStyle: pw.TextStyle(font: fontBold, fontSize: 10, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal800),
            cellStyle: pw.TextStyle(font: fontReg, fontSize: 10),
            cellAlignment: pw.Alignment.center,
          ),
          pw.SizedBox(height: 12),
          pw.Text('أبرز التحسينات المقترحة (ماذا يرفع نسبتك؟)',
              style: pw.TextStyle(font: fontBold, fontSize: 13, color: PdfColors.teal800)),
          ...report.whatIfs.map(
            (w) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 2),
              child: pw.Text(
                '• ${w.titleAr} (+${w.deltaPct.toStringAsFixed(1)}% ← ${w.projectedAcceptancePct.toStringAsFixed(1)}%)',
                style: pw.TextStyle(font: fontReg, fontSize: 10),
              ),
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            AppConstants.simulationDisclaimerAr,
            style: pw.TextStyle(font: fontBold, fontSize: 9, color: PdfColors.red800),
          ),
        ],
      ),
    );
    return pdf.save();
  }

  static pw.Widget _watermarkBanner(pw.Font bold) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: pw.BoxDecoration(
        color: PdfColors.amber100,
        border: pw.Border.all(color: PdfColors.amber700, width: 1.2),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Text(
        'تدريبي • PRACTICE ONLY — ${AppConstants.disclaimerBannerAr}',
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.brown900),
      ),
    );
  }

  static pw.Widget _kv(String k, String v, pw.Font bold, pw.Font reg) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(v, style: pw.TextStyle(font: reg, fontSize: 10.5)),
          pw.Text(k, style: pw.TextStyle(font: bold, fontSize: 10.5)),
        ],
      ),
    );
  }
}
