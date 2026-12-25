import 'dart:io';
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:tesseract_ocr/ocr_engine_config.dart';
import 'package:tesseract_ocr/tesseract_ocr.dart';
import '../core/constants.dart';
import '../models/app_models.dart';

class FileValidationResult {
  final bool valid;
  final String extension;
  final int sizeBytes;
  final String errorAr;
  final String errorEn;
  final bool isImage;

  const FileValidationResult({
    required this.valid,
    required this.extension,
    required this.sizeBytes,
    this.errorAr = '',
    this.errorEn = '',
    this.isImage = false,
  });
}

class OcrScanResult {
  final String text;
  final double confidence; // 0..100
  final String status; // matched | mismatch | needs_review | invalid
  final String noteAr;
  final String noteEn;

  const OcrScanResult({
    required this.text,
    required this.confidence,
    required this.status,
    required this.noteAr,
    required this.noteEn,
  });
}

class OcrService {
  /// Validates file type, max size (5 MB), non-empty, magic bytes, and blank image detection.
  static FileValidationResult validateBytes({
    required String fileName,
    required Uint8List bytes,
    required EligibilityRulesConfig rules,
  }) {
    final ext = p.extension(fileName).replaceFirst('.', '').toLowerCase();
    if (!rules.allowedDocumentExtensions.contains(ext)) {
      return FileValidationResult(
        valid: false,
        extension: ext,
        sizeBytes: bytes.length,
        errorAr: 'صيغة غير مدعومة ($ext). المسموح: PDF، JPG، PNG، GIF فقط.',
        errorEn: 'Unsupported format ($ext). Allowed: PDF, JPG, PNG, GIF.',
      );
    }
    if (bytes.isEmpty) {
      return FileValidationResult(
        valid: false,
        extension: ext,
        sizeBytes: 0,
        errorAr: 'الملف فارغ (0 بايت) وتم رفضه.',
        errorEn: 'File is empty (0 bytes) and was rejected.',
      );
    }
    if (bytes.length > rules.maxDocumentSizeBytes) {
      return FileValidationResult(
        valid: false,
        extension: ext,
        sizeBytes: bytes.length,
        errorAr: 'حجم الملف يتجاوز الحد الأقصى (5 ميجابايت).',
        errorEn: 'File size exceeds the 5 MB limit.',
      );
    }

    // Check magic bytes to detect corrupt/spoofed files
    if (ext == 'pdf') {
      final isPdf = bytes.length >= 4 &&
          bytes[0] == 0x25 && // %
          bytes[1] == 0x50 && // P
          bytes[2] == 0x44 && // D
          bytes[3] == 0x46; // F
      if (!isPdf) {
        return FileValidationResult(
          valid: false,
          extension: ext,
          sizeBytes: bytes.length,
          errorAr: 'ملف PDF تالف أو غير صالح.',
          errorEn: 'Corrupt or invalid PDF file.',
        );
      }
      return FileValidationResult(valid: true, extension: ext, sizeBytes: bytes.length, isImage: false);
    }

    // Image verification
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null || decoded.width < 10 || decoded.height < 10) {
        return FileValidationResult(
          valid: false,
          extension: ext,
          sizeBytes: bytes.length,
          errorAr: 'ملف الصورة تالف أو أبعاده صغيرة جداً.',
          errorEn: 'Image file is corrupt or too small.',
          isImage: true,
        );
      }
      // Blank / solid color page check
      if (_isMostlyBlank(decoded)) {
        return FileValidationResult(
          valid: false,
          extension: ext,
          sizeBytes: bytes.length,
          errorAr: 'الصورة تبدو فارغة أو بلون واحد تقريباً. يرجى إعادة التصوير بوضوح.',
          errorEn: 'Image appears blank or nearly solid-colored. Please re-capture clearly.',
          isImage: true,
        );
      }
      return FileValidationResult(valid: true, extension: ext, sizeBytes: bytes.length, isImage: true);
    } catch (_) {
      return FileValidationResult(
        valid: false,
        extension: ext,
        sizeBytes: bytes.length,
        errorAr: 'تعذر قراءة الصورة؛ قد يكون الملف تالفاً.',
        errorEn: 'Failed to decode image; file may be corrupt.',
        isImage: true,
      );
    }
  }

  static bool _isMostlyBlank(img.Image image) {
    final stepX = (image.width / 16).ceil().clamp(1, 50);
    final stepY = (image.height / 16).ceil().clamp(1, 50);
    double sum = 0;
    double sumSq = 0;
    int count = 0;
    for (int y = 0; y < image.height; y += stepY) {
      for (int x = 0; x < image.width; x += stepX) {
        final px = image.getPixel(x, y);
        final lum = 0.299 * px.r + 0.587 * px.g + 0.114 * px.b;
        sum += lum;
        sumSq += lum * lum;
        count++;
      }
    }
    if (count == 0) return true;
    final mean = sum / count;
    final variance = (sumSq / count) - (mean * mean);
    return variance < 25.0; // Almost uniform color (blank scan)
  }

  /// Performs on-device OCR using Tesseract (ara+eng) on Android.
  /// Never calls ML Kit for Arabic and never uploads documents to cloud AI.
  static Future<OcrScanResult> scanDocumentOnDevice({
    required DocumentRecord doc,
    required ApplicationDraft draft,
  }) async {
    if (doc.extension == 'pdf') {
      return const OcrScanResult(
        text: '',
        confidence: 55,
        status: 'needs_review',
        noteAr: 'ملفات PDF تحتاج تحويل صورة أو مراجعة بشرية. ${AppConstants.ocrWarningAr}',
        noteEn: 'PDF requires image rendering or human review. ${AppConstants.ocrWarningEn}',
      );
    }
    final file = File(doc.filePath);
    if (!await file.exists()) {
      return const OcrScanResult(
        text: '',
        confidence: 0,
        status: 'invalid',
        noteAr: 'تعذر العثور على الملف على الجهاز.',
        noteEn: 'File not found on device.',
      );
    }

    try {
      final extracted = await TesseractOcr.extractText(
        doc.filePath,
        config: OCRConfig(
          language: 'ara+eng',
          engine: OCREngine.tesseract,
        ),
      );
      final cleanText = extracted.trim();
      final confidence = _estimateConfidence(cleanText);
      return evaluateExtractedText(
        slot: doc.slot,
        extractedText: cleanText,
        confidence: confidence,
        draft: draft,
      );
    } catch (e) {
      return OcrScanResult(
        text: '',
        confidence: 0,
        status: 'needs_review',
        noteAr: 'تعذر تشغيل محرك Tesseract محلياً؛ مطلوب مراجعة بشرية. (${e.runtimeType})',
        noteEn: 'Local Tesseract OCR unavailable; human review required. (${e.runtimeType})',
      );
    }
  }

  static double _estimateConfidence(String text) {
    if (text.isEmpty) return 0;
    final len = text.length;
    final meaningful = RegExp(r'[\u0600-\u06FFA-Za-z0-9]').allMatches(text).length;
    final ratio = meaningful / len;
    double score = 30.0 + (ratio * 55.0);
    if (len >= 40) score += 10.0;
    if (len < 15) score -= 25.0;
    return score.clamp(0.0, 96.0);
  }

  /// Cross-checks extracted OCR text against slot expectations & user profile (never claiming authenticity!).
  static OcrScanResult evaluateExtractedText({
    required String slot,
    required String extractedText,
    required double confidence,
    required ApplicationDraft draft,
  }) {
    if (confidence < 60 || extractedText.trim().length < 15) {
      return OcrScanResult(
        text: extractedText,
        confidence: confidence,
        status: 'needs_review',
        noteAr: 'مطلوب مراجعة بشرية: انخفاض جودة القراءة الآلية. ${AppConstants.ocrWarningAr}',
        noteEn: 'Human review required: low OCR confidence. ${AppConstants.ocrWarningEn}',
      );
    }

    final lower = extractedText.toLowerCase();
    // Detect obvious wrong document type
    final looksLikeDiploma = lower.contains('شهادة') || lower.contains('ثانوية') || lower.contains('diploma') || lower.contains('certificate') || lower.contains('transcript') || lower.contains('كشف');
    final looksLikeId = lower.contains('جواز') || lower.contains('بطاقة') || lower.contains('هوية') || lower.contains('passport') || lower.contains('identity') || lower.contains('nationality');

    if (slot == 'diploma' || slot == 'transcript' || slot == 'enrollment') {
      if (looksLikeId && !looksLikeDiploma) {
        return OcrScanResult(
          text: extractedText,
          confidence: confidence,
          status: 'mismatch',
          noteAr: 'مستند خاطئ محتمل: يبدو أنه هوية/جواز وليس شهادة دراسية. مطلوب مراجعة بشرية.',
          noteEn: 'Possible wrong document: looks like an ID/passport instead of an academic document.',
        );
      }
    }
    if (slot == 'id_doc') {
      if (looksLikeDiploma && !looksLikeId) {
        return OcrScanResult(
          text: extractedText,
          confidence: confidence,
          status: 'mismatch',
          noteAr: 'مستند خاطئ محتمل: يبدو أنه شهادة دراسية وليس وثيقة هوية. مطلوب مراجعة بشرية.',
          noteEn: 'Possible wrong document: looks like a certificate instead of an ID document.',
        );
      }
    }

    // Optional soft name check without logging sensitive data
    final fn = draft.firstName.trim().toLowerCase();
    final ln = draft.lastName.trim().toLowerCase();
    final nameHit = (fn.length >= 2 && lower.contains(fn)) || (ln.length >= 2 && lower.contains(ln));

    if (nameHit && confidence >= 65) {
      return OcrScanResult(
        text: extractedText,
        confidence: confidence,
        status: 'matched',
        noteAr: 'البيانات متطابقة أولياً — لا يعني ذلك أن الوثيقة أصلية.',
        noteEn: 'Data initially matches — does not mean the document is authentic.',
      );
    }

    return OcrScanResult(
      text: extractedText,
      confidence: confidence,
      status: 'needs_review',
      noteAr: 'مطلوب مراجعة بشرية: لم يُعثر على تطابق واضح مع الاسم/النوع. ${AppConstants.ocrWarningAr}',
      noteEn: 'Human review required: no clear name/type match. ${AppConstants.ocrWarningEn}',
    );
  }
}
