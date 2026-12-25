import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';

// --- Section 19: Interview Location ---
class InterviewLocationScreen extends ConsumerWidget {
  const InterviewLocationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final cfg = ref.watch(configProvider).valueOrNull;
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secInterviewLocation];
    if (cfg == null) return const Center(child: CircularProgressIndicator());

    final country = cfg.countryByCode(d.interviewCountryCode) ?? cfg.countries.first;
    final cities = country.interviewCities.isEmpty ? ['عبر الإنترنت'] : country.interviewCities;
    final selectedCity = cities.contains(d.interviewCity) ? d.interviewCity : cities.first;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '19. مكان المقابلة المفضل' : '19. Interview Location',
          subtitle: isAr ? 'اختر الدولة والمدينة التي تفضل إجراء المقابلة الشخصية فيها.' : 'Select your preferred country and city for the interview.',
          icon: Icons.location_on_outlined,
          status: status,
          isAr: isAr,
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  value: country.code,
                  decoration: InputDecoration(labelText: isAr ? 'الدولة' : 'Country'),
                  items: cfg.countries
                      .map((c) => DropdownMenuItem(value: c.code, child: Text(isAr ? c.nameAr : c.nameEn)))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    final newC = cfg.countryByCode(v);
                    ref.read(draftProvider.notifier).update((x) {
                      x.interviewCountryCode = v;
                      x.interviewCity = newC?.interviewCities.isNotEmpty == true ? newC!.interviewCities.first : 'عبر الإنترنت';
                    });
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedCity,
                  decoration: InputDecoration(labelText: isAr ? 'المدينة' : 'City'),
                  items: cities.map((city) => DropdownMenuItem(value: city, child: Text(city))).toList(),
                  onChanged: (v) => ref.read(draftProvider.notifier).update((x) => x.interviewCity = v ?? selectedCity),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// --- Section 20: Joint / Additional Programs ---
class JointProgramsScreen extends ConsumerWidget {
  const JointProgramsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final cfg = ref.watch(configProvider).valueOrNull;
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secJointPrograms];
    if (cfg == null) return const Center(child: CircularProgressIndicator());

    final userCountry = cfg.countryByCode(d.nationalityCode);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '20. البرامج الإضافية المشتركة' : '20. Joint Scholarship Programs',
          subtitle: isAr
              ? 'الأهلية تُحسب من ملف joint_programs.json بناءً على جنسيتك (${userCountry?.nameAr ?? d.nationalityCode}).'
              : 'Eligibility is loaded from joint_programs.json for ${userCountry?.nameEn ?? d.nationalityCode}.',
          icon: Icons.handshake_outlined,
          status: status,
          isAr: isAr,
        ),
        ...cfg.jointPrograms.map((jp) {
          final eligible = jp.isCountryEligible(d.nationalityCode);
          final selected = d.selectedJointProgramIds.contains(jp.id);
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(isAr ? jp.nameAr : jp.nameEn, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      ),
                      Chip(
                        label: Text(
                          eligible ? (isAr ? 'متاح لجنسيتك' : 'Eligible') : (isAr ? 'غير متاح حالياً' : 'Not listed'),
                          style: const TextStyle(color: Colors.white, fontSize: 11),
                        ),
                        backgroundColor: eligible ? AppColors.statusComplete : Colors.grey,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(isAr ? jp.descriptionAr : jp.descriptionEn, style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 6),
                  Text(isAr ? jp.loanNoteAr : jp.loanNoteEn, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                  const SizedBox(height: 4),
                  Text(isAr ? '⚠️ ${jp.verificationWarningAr}' : '⚠️ ${jp.verificationWarningEn}', style: const TextStyle(fontSize: 11.5, color: AppColors.statusReview)),
                  if (eligible)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: selected,
                      title: Text(isAr ? 'أرغب بالتقديم في هذا البرنامج المشترك (اختياري)' : 'Opt in to this joint program'),
                      onChanged: (v) {
                        ref.read(draftProvider.notifier).update((x) {
                          if (v == true && !x.selectedJointProgramIds.contains(jp.id)) {
                            x.selectedJointProgramIds.add(jp.id);
                          } else if (v != true) {
                            x.selectedJointProgramIds.remove(jp.id);
                          }
                        });
                      },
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
