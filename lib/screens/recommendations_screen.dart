import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/app_models.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';

class RecommendationsScreen extends ConsumerWidget {
  const RecommendationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final cfg = ref.watch(configProvider).valueOrNull;
    final score = ref.watch(fileScoreProvider);
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secRecommendations];
    final maxLetters = cfg?.eligibility.maxRecommendations ?? 20;

    void upd(void Function(ApplicationDraft) fn) => ref.read(draftProvider.notifier).update(fn);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr
              ? '17. خطابات التوصية الورقية (${d.recommendations.length}/$maxLetters)'
              : '17. Recommendation Letters (${d.recommendations.length}/$maxLetters)',
          subtitle: isAr
              ? 'اختيارية، تُصوّر ورقياً وتُرفع (صفحة أو أكثر). تُقيّم بشكل منفصل من 10 ويُعرض أفضل خطاب فقط ولا تزيد النقاط بعدد الخطابات.'
              : 'Optional, 0–20 paper letters photographed/uploaded. Scored separately /10 (best letter only).',
          icon: Icons.mark_email_read_outlined,
          status: status,
          isAr: isAr,
        ),
        if (score?.bestRecommendation != null)
          Card(
            color: AppColors.tertiary.withValues(alpha: 0.1),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr
                        ? 'أفضل خطاب توصية: ${score!.bestRecommendation!.authorName} — ${score.bestRecommendation!.score.toStringAsFixed(1)} / 10'
                        : 'Best Letter: ${score!.bestRecommendation!.authorName} — ${score.bestRecommendation!.score.toStringAsFixed(1)} / 10',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.tertiary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAr
                        ? 'المعرفة: ${score.bestRecommendation!.familiarity.toStringAsFixed(1)}/3 • الأمثلة: ${score.bestRecommendation!.examples.toStringAsFixed(1)}/3 • التوقيع والتواصل: ${score.bestRecommendation!.signatureContact.toStringAsFixed(1)}/2 • الارتباط: ${score.bestRecommendation!.relevance.toStringAsFixed(1)}/2'
                        : 'Familiarity: ${score.bestRecommendation!.familiarity.toStringAsFixed(1)}/3 • Examples: ${score.bestRecommendation!.examples.toStringAsFixed(1)}/3 • Signature: ${score.bestRecommendation!.signatureContact.toStringAsFixed(1)}/2 • Relevance: ${score.bestRecommendation!.relevance.toStringAsFixed(1)}/2',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ElevatedButton.icon(
          onPressed: () {
            if (d.recommendations.length >= maxLetters) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(isAr ? 'الحد الأقصى $maxLetters خطاب توصية فقط!' : 'Maximum $maxLetters letters allowed!')),
              );
              return;
            }
            upd((x) => x.recommendations.add(RecommendationLetter(id: const Uuid().v4())));
          },
          icon: const Icon(Icons.add),
          label: Text(isAr ? 'إضافة خطاب توصية ورقي جديد' : 'Add Recommendation Letter'),
        ),
        const SizedBox(height: 8),
        ...d.recommendations.asMap().entries.map((entry) {
          final i = entry.key;
          final r = entry.value;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${isAr ? "خطاب توصية" : "Letter"} #${i + 1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => upd((x) => x.recommendations.removeAt(i)),
                      ),
                    ],
                  ),
                  TextFormField(initialValue: r.authorName, decoration: InputDecoration(labelText: isAr ? 'اسم الكاتب' : 'Author Name'), onChanged: (v) => upd((x) => x.recommendations[i].authorName = v)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: TextFormField(initialValue: r.jobTitle, decoration: InputDecoration(labelText: isAr ? 'وظيفته' : 'Job Title'), onChanged: (v) => upd((x) => x.recommendations[i].jobTitle = v))),
                      const SizedBox(width: 8),
                      Expanded(child: TextFormField(initialValue: r.institution, decoration: InputDecoration(labelText: isAr ? 'جهته' : 'Institution'), onChanged: (v) => upd((x) => x.recommendations[i].institution = v))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(initialValue: r.contact, decoration: InputDecoration(labelText: isAr ? 'بريده أو هاتفه (اختياري محلياً)' : 'Email/Phone'), onChanged: (v) => upd((x) => x.recommendations[i].contact = v)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: TextFormField(initialValue: r.relationship, decoration: InputDecoration(labelText: isAr ? 'علاقته بالطالب' : 'Relationship'), onChanged: (v) => upd((x) => x.recommendations[i].relationship = v))),
                      const SizedBox(width: 8),
                      Expanded(child: TextFormField(initialValue: r.knownDuration, decoration: InputDecoration(labelText: isAr ? 'مدة المعرفة' : 'Duration'), onChanged: (v) => upd((x) => x.recommendations[i].knownDuration = v))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(initialValue: r.date, decoration: InputDecoration(labelText: isAr ? 'التاريخ (YYYY-MM-DD)' : 'Date'), onChanged: (v) => upd((x) => x.recommendations[i].date = v)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [
                      FilterChip(label: Text(isAr ? 'معرفة جيدة' : 'Well known'), selected: r.knowsStudentWell, onSelected: (v) => upd((x) => x.recommendations[i].knowsStudentWell = v)),
                      FilterChip(label: Text(isAr ? 'أمثلة ملموسة' : 'Concrete examples'), selected: r.hasConcreteExamples, onSelected: (v) => upd((x) => x.recommendations[i].hasConcreteExamples = v)),
                      FilterChip(label: Text(isAr ? 'توقيع وبيانات' : 'Signed'), selected: r.hasSignatureAndContact, onSelected: (v) => upd((x) => x.recommendations[i].hasSignatureAndContact = v)),
                      FilterChip(label: Text(isAr ? 'مرتبط بالتخصص' : 'Relevant'), selected: r.relevantToMajor, onSelected: (v) => upd((x) => x.recommendations[i].relevantToMajor = v)),
                    ],
                  ),
                  const Divider(),
                  Text('${isAr ? "صفحات الخطاب المرفوعة" : "Uploaded Pages"}: ${r.pagePaths.length}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: Text(isAr ? 'تصوير بالكاميرا' : 'Camera'),
                        onPressed: () async {
                          final img = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 85);
                          if (img != null) upd((x) => x.recommendations[i].pagePaths.add(img.path));
                        },
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.upload_file, size: 18),
                        label: Text(isAr ? 'رفع ملف/صورة' : 'Upload'),
                        onPressed: () async {
                          final res = await FilePicker.platform.pickFiles(allowMultiple: true);
                          if (res != null) {
                            upd((x) {
                              for (final f in res.files) {
                                if (f.path != null) x.recommendations[i].pagePaths.add(f.path!);
                              }
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
