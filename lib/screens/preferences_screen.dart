import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';

class PreferencesScreen extends ConsumerStatefulWidget {
  const PreferencesScreen({super.key});

  @override
  ConsumerState<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends ConsumerState<PreferencesScreen> {
  String _search = '';
  String _langFilter = 'all';
  String _paceFilter = 'all';
  bool _onlyEligibleGpa = false;

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final cfg = ref.watch(configProvider).valueOrNull;
    final score = ref.watch(fileScoreProvider);
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secPreferences];
    if (cfg == null) return const Center(child: CircularProgressIndicator());

    final maxPrefs = cfg.eligibility.maxPreferences;
    final userGpa = d.computeGradePercent();

    final filtered = cfg.programs.where((p) {
      final u = cfg.universityById(p.universityId);
      if (_langFilter != 'all' && p.language != _langFilter) return false;
      if (_paceFilter != 'all' && (u?.cityPace ?? 'quiet') != _paceFilter) return false;
      if (_onlyEligibleGpa && userGpa < p.minGrade) return false;
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        final hit = p.nameAr.toLowerCase().contains(q) ||
            p.nameEn.toLowerCase().contains(q) ||
            (u?.nameAr.toLowerCase().contains(q) ?? false) ||
            (u?.nameEn.toLowerCase().contains(q) ?? false) ||
            (u?.cityAr.toLowerCase().contains(q) ?? false);
        if (!hit) return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '15. الرغبات (${d.preferenceProgramIds.length}/$maxPrefs)' : '15. Preferences (${d.preferenceProgramIds.length}/$maxPrefs)',
          subtitle: isAr
              ? 'اختر حتى 12 برنامجاً مع السحب لإعادة الترتيب. الترتيب غير الموثق يُكتب صراحة «غير متوفر».'
              : 'Pick up to 12 programs and drag to reorder. Unverified rankings are marked Unavailable.',
          icon: Icons.format_list_numbered,
          status: status,
          isAr: isAr,
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  value: cfg.trackLabels.containsKey(d.targetMajorTrack) ? d.targetMajorTrack : 'computer_engineering',
                  decoration: InputDecoration(labelText: isAr ? 'التخصص الأساسي (لحساب التناسق)' : 'Primary Target Track'),
                  items: cfg.trackLabels.keys
                      .map((k) => DropdownMenuItem(value: k, child: Text(cfg.trackLabel(k, isAr))))
                      .toList(),
                  onChanged: (v) => ref.read(draftProvider.notifier).update((x) => x.targetMajorTrack = v ?? 'computer_engineering'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(isAr ? 'أقبل بتخصص بديل في حال عدم توفر الرغبات' : 'Accept alternative major'),
                  value: d.acceptAlternativeMajor,
                  onChanged: (v) => ref.read(draftProvider.notifier).update((x) => x.acceptAlternativeMajor = v),
                ),
                if (score != null)
                  Text(
                    isAr
                        ? 'تناسق الرغبات الحالي: ${score.compatiblePreferencesCount}/${score.totalPreferencesCount} → ${score.coherenceScore.toStringAsFixed(1)} / 15'
                        : 'Coherence: ${score.compatiblePreferencesCount}/${score.totalPreferencesCount} → ${score.coherenceScore.toStringAsFixed(1)} / 15',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
              ],
            ),
          ),
        ),
        // Selected draggable list
        if (d.preferenceProgramIds.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            isAr ? 'رغباتك المرتبة (اسحب للتبديل):' : 'Your ranked preferences (drag to reorder):',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
          ),
          const SizedBox(height: 6),
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: d.preferenceProgramIds.length,
            onReorder: (oldIdx, newIdx) {
              ref.read(draftProvider.notifier).update((x) {
                if (newIdx > oldIdx) newIdx -= 1;
                final item = x.preferenceProgramIds.removeAt(oldIdx);
                x.preferenceProgramIds.insert(newIdx, item);
              });
            },
            itemBuilder: (ctx, i) {
              final pid = d.preferenceProgramIds[i];
              final p = cfg.programById(pid);
              final u = p == null ? null : cfg.universityById(p.universityId);
              return Card(
                key: ValueKey('pref_$pid'),
                child: ListTile(
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: AppColors.primary,
                    child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                  title: Text(isAr ? (p?.nameAr ?? pid) : (p?.nameEn ?? pid), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                  subtitle: Text('${isAr ? (u?.nameAr ?? "") : (u?.nameEn ?? "")} • ${p?.language ?? ""}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () => ref.read(draftProvider.notifier).update((x) => x.preferenceProgramIds.remove(pid)),
                  ),
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 12),
        // Filters
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    labelText: isAr ? 'ابحث باسم الجامعة أو التخصص أو المدينة' : 'Search university, major, or city',
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(label: Text(isAr ? 'الكل' : 'All langs'), selected: _langFilter == 'all', onSelected: (_) => setState(() => _langFilter = 'all')),
                    ChoiceChip(label: const Text('English'), selected: _langFilter == 'English', onSelected: (_) => setState(() => _langFilter = 'English')),
                    ChoiceChip(label: const Text('Turkish'), selected: _langFilter == 'Turkish', onSelected: (_) => setState(() => _langFilter = 'Turkish')),
                    ChoiceChip(label: Text(isAr ? 'مدينة هادئة' : 'Quiet city'), selected: _paceFilter == 'quiet', onSelected: (_) => setState(() => _paceFilter = _paceFilter == 'quiet' ? 'all' : 'quiet')),
                    ChoiceChip(label: Text(isAr ? 'مدينة مزدحمة' : 'Busy city'), selected: _paceFilter == 'busy', onSelected: (_) => setState(() => _paceFilter = _paceFilter == 'busy' ? 'all' : 'busy')),
                    FilterChip(label: Text(isAr ? 'مناسب لمعدلي فقط' : 'Matches GPA'), selected: _onlyEligibleGpa, onSelected: (v) => setState(() => _onlyEligibleGpa = v)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        ...filtered.map((p) {
          final u = cfg.universityById(p.universityId);
          final selected = d.preferenceProgramIds.contains(p.id);
          final meetsGpa = userGpa >= p.minGrade;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isAr ? '${p.nameAr} — ${u?.nameAr ?? ""}' : '${p.nameEn} — ${u?.nameEn ?? ""}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                      ),
                      selected
                          ? const Icon(Icons.check_circle, color: AppColors.statusComplete)
                          : TextButton(
                              onPressed: () {
                                if (d.preferenceProgramIds.length >= maxPrefs) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(isAr ? 'الحد الأقصى $maxPrefs رغبة فقط!' : 'Max $maxPrefs preferences allowed!')),
                                  );
                                  return;
                                }
                                ref.read(draftProvider.notifier).update((x) => x.preferenceProgramIds.add(p.id));
                              },
                              child: Text(isAr ? 'إضافة' : 'Add'),
                            ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Chip(label: Text('${isAr ? (u?.cityAr ?? "") : (u?.cityEn ?? "")} (${u?.cityPace == "quiet" ? (isAr ? "هادئة" : "Quiet") : (isAr ? "مزدحمة" : "Busy")})', style: const TextStyle(fontSize: 11)), visualDensity: VisualDensity.compact),
                      Chip(label: Text(p.language, style: const TextStyle(fontSize: 11)), visualDensity: VisualDensity.compact),
                      Chip(
                        label: Text('${isAr ? "الحد" : "Min"}: ${p.minGrade.toStringAsFixed(0)}%', style: TextStyle(fontSize: 11, color: meetsGpa ? AppColors.statusComplete : AppColors.statusMissing)),
                        visualDensity: VisualDensity.compact,
                      ),
                      Chip(label: Text('${isAr ? "مقاعد (مثال تدريبي)" : "Seats (demo)"}: ${p.seatsSample}', style: const TextStyle(fontSize: 11)), visualDensity: VisualDensity.compact),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAr
                        ? 'الترتيب العالمي: ${u?.globalRank ?? "غير متوفر"} | المحلي: ${u?.localRank ?? "غير متوفر"} • المصدر: ${u?.rankSource ?? "غير متوفر"} (${u?.rankYear ?? "غير متوفر"})'
                        : 'Global Rank: ${u?.globalRank ?? "N/A"} | Local: ${u?.localRank ?? "N/A"} • Source: ${u?.rankSource ?? "N/A"} (${u?.rankYear ?? "N/A"})',
                    style: TextStyle(fontSize: 11.5, color: Theme.of(context).textTheme.bodySmall?.color),
                  ),
                  Text(
                    isAr ? 'الشروط: ${p.requirementsAr}' : 'Req: ${p.requirementsEn}',
                    style: const TextStyle(fontSize: 11.5),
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
