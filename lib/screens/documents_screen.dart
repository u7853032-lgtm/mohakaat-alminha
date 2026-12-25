import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/app_models.dart';
import '../providers/app_providers.dart';
import '../services/ocr_service.dart';
import '../widgets/common_widgets.dart';

class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  String? _scanningDocId;

  static const _slots = [
    ('id_doc', 'وثيقة الهوية / جواز السفر', 'ID / Passport', true),
    ('photo', 'الصورة الشخصية', 'Personal Photo', true),
    ('diploma', 'شهادة الثانوية (للمتخرج)', 'High School Diploma', false),
    ('enrollment', 'إفادة القيد (لطالب السنة النهائية)', 'Enrollment Proof (Final Year)', false),
    ('transcript', 'كشف الدرجات', 'Academic Transcript', true),
    ('test', 'نتائج الاختبارات الدولية', 'Intl Test Score', false),
    ('language', 'شهادات اللغة', 'Language Certificate', false),
    ('activity', 'إثباتات الأنشطة والشهادات', 'Activity Proof', false),
  ];

  Future<void> _pickForSlot(String slot) async {
    final cfg = ref.read(configProvider).valueOrNull;
    if (cfg == null) return;
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'gif'],
    );
    if (res == null || res.files.isEmpty) return;
    final pf = res.files.single;
    final path = pf.path;
    if (path == null) return;

    final file = File(path);
    final bytes = await file.readAsBytes();
    final check = OcrService.validateBytes(
      fileName: pf.name,
      bytes: bytes,
      rules: cfg.eligibility,
    );

    if (!check.valid) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.statusMissing,
            content: Text(ref.read(localeProvider).languageCode == 'ar' ? check.errorAr : check.errorEn),
          ),
        );
      }
      return;
    }

    final rec = DocumentRecord(
      id: const Uuid().v4(),
      slot: slot,
      fileName: pf.name,
      filePath: path,
      extension: check.extension,
      sizeBytes: check.sizeBytes,
      ocrStatus: 'not_scanned',
      ocrNote: AppConstants.ocrWarningAr,
    );

    ref.read(draftProvider.notifier).update((d) {
      d.documents.removeWhere((x) => x.slot == slot);
      d.documents.add(rec);
      if (slot == 'id_doc') d.idAttachmentPath = path;
      if (slot == 'diploma') d.diplomaPath = path;
      if (slot == 'enrollment') d.enrollmentProofPath = path;
      if (slot == 'transcript') d.transcriptPath = path;
      if (slot == 'photo') d.photoPath = path;
    }, immediate: true);
  }

  Future<void> _runOcr(DocumentRecord doc) async {
    setState(() => _scanningDocId = doc.id);
    final res = await OcrService.scanDocumentOnDevice(
      doc: doc,
      draft: ref.read(draftProvider),
    );
    ref.read(draftProvider.notifier).update((d) {
      final idx = d.documents.indexWhere((x) => x.id == doc.id);
      if (idx != -1) {
        d.documents[idx].ocrText = res.text;
        d.documents[idx].ocrConfidence = res.confidence;
        d.documents[idx].ocrStatus = res.status;
        d.documents[idx].ocrNote = res.noteAr;
      }
    }, immediate: true);
    if (mounted) setState(() => _scanningDocId = null);
  }

  void _previewDoc(DocumentRecord doc) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(doc.fileName),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (doc.extension != 'pdf' && File(doc.filePath).existsSync())
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(File(doc.filePath), height: 220, fit: BoxFit.contain),
                )
              else
                const Icon(Icons.picture_as_pdf, size: 72, color: Colors.redAccent),
              const SizedBox(height: 10),
              Text('الحجم: ${(doc.sizeBytes / 1024).toStringAsFixed(1)} KB • الصيغة: ${doc.extension.toUpperCase()}'),
              Text('ثقة OCR: ${doc.ocrConfidence.toStringAsFixed(0)}% • الحالة: ${doc.ocrStatus}'),
              const SizedBox(height: 6),
              Text(doc.ocrNote, style: const TextStyle(fontSize: 12.5, color: AppColors.statusReview)),
              if (doc.ocrText.isNotEmpty) ...[
                const Divider(),
                const Text('النص المستخرج (محلياً على الجهاز):', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(doc.ocrText, style: const TextStyle(fontSize: 12)),
              ],
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secDocuments];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '18. المستندات والفحص المحلي (Tesseract)' : '18. Documents & On-device OCR',
          subtitle: isAr
              ? 'PDF/JPG/PNG/GIF حتى 5 ميجا. فحص على الجهاز بـ Tesseract (ara+eng) ولا يُرفع أي مستند للسحابة.'
              : 'PDF/JPG/PNG/GIF up to 5 MB. On-device Tesseract (ara+eng). Never sent to cloud.',
          icon: Icons.document_scanner_outlined,
          status: status,
          isAr: isAr,
        ),
        Container(
          padding: const EdgeInsets.all(10),
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: AppColors.statusReview.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.statusReview.withValues(alpha: 0.3)),
          ),
          child: Text(
            isAr ? AppConstants.ocrWarningAr : AppConstants.ocrWarningEn,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.statusReview),
            textAlign: TextAlign.center,
          ),
        ),
        ..._slots.map((s) {
          final slotKey = s.$1;
          final title = isAr ? s.$2 : s.$3;
          final requiredSlot = s.$4 || (slotKey == 'diploma' && d.isGraduated) || (slotKey == 'enrollment' && !d.isGraduated);
          DocumentRecord? existing;
          for (final x in d.documents) {
            if (x.slot == slotKey) existing = x;
          }
          final scanning = existing != null && _scanningDocId == existing.id;

          Color badgeColor = requiredSlot ? AppColors.statusMissing : AppColors.statusOptional;
          if (existing != null) {
            if (existing.ocrStatus == 'matched') {
              badgeColor = AppColors.statusComplete;
            } else if (existing.ocrStatus == 'mismatch' || existing.ocrStatus == 'needs_review') {
              badgeColor = AppColors.statusReview;
            } else {
              badgeColor = AppColors.primary;
            }
          }

          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(existing == null ? Icons.upload_file_outlined : Icons.description_outlined, color: badgeColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          requiredSlot ? '$title *' : title,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _pickForSlot(slotKey),
                        child: Text(existing == null ? (isAr ? 'رفع ملف' : 'Upload') : (isAr ? 'استبدال' : 'Replace')),
                      ),
                    ],
                  ),
                  if (existing != null) ...[
                    Text(
                      '${existing.fileName} (${(existing.sizeBytes / 1024).toStringAsFixed(0)} KB)',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      existing.ocrNote,
                      style: TextStyle(fontSize: 11.5, color: badgeColor, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _previewDoc(existing!),
                          icon: const Icon(Icons.visibility_outlined, size: 17),
                          label: Text(isAr ? 'معاينة' : 'Preview'),
                        ),
                        ElevatedButton.icon(
                          onPressed: scanning ? null : () => _runOcr(existing!),
                          icon: scanning
                              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.document_scanner, size: 17),
                          label: Text(isAr ? 'فحص OCR (عربي+إنجليزي)' : 'Scan OCR (ara+eng)'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
