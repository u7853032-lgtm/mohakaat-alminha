import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../widgets/common_widgets.dart';

// --- Section 5: Personal ---
class PersonalSectionScreen extends ConsumerWidget {
  const PersonalSectionScreen({super.key});

  Future<void> _pickAndCropPhoto(BuildContext context, WidgetRef ref) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;
    try {
      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 3, ratioY: 4),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'قص الصورة الشخصية',
            toolbarColor: AppColors.primary,
            toolbarWidgetColor: Colors.white,
            lockAspectRatio: true,
          ),
        ],
      );
      final finalPath = cropped?.path ?? picked.path;
      ref.read(draftProvider.notifier).update((d) => d.photoPath = finalPath, immediate: true);
    } catch (_) {
      ref.read(draftProvider.notifier).update((d) => d.photoPath = picked.path, immediate: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final cfg = ref.watch(configProvider).valueOrNull;
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secPersonal];
    final locked = d.personalDataLocked;

    void upd(void Function(dynamic) fn) {
      if (locked) return;
      ref.read(draftProvider.notifier).update(fn);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '5. البيانات الشخصية' : '5. Personal Information',
          subtitle: isAr
              ? 'الديانة والعرق والإعاقة ورقم الهوية اختيارية تماماً ولا تدخل التقييم ولا تُرسل لأي API.'
              : 'Religion, ethnicity, disability, and ID number are strictly optional and never scored/sent.',
          icon: Icons.person_outline,
          status: status,
          isAr: isAr,
        ),
        if (locked)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: AppColors.statusReview.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.statusReview.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock, color: AppColors.statusReview),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isAr
                        ? 'البيانات الشخصية مقفلة بعد الموافقة على شروط الطلب. لتعديلها توجه لقسم 14 لإلغاء المسودة.'
                        : 'Personal data is locked after accepting terms. Go to Section 14 to unlock by resetting draft.',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                // Photo with crop
                Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                      backgroundImage: d.photoPath.isNotEmpty && File(d.photoPath).existsSync()
                          ? FileImage(File(d.photoPath))
                          : null,
                      child: d.photoPath.isEmpty || !File(d.photoPath).existsSync()
                          ? const Icon(Icons.person, size: 36, color: AppColors.primary)
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: locked ? null : () => _pickAndCropPhoto(context, ref),
                        icon: const Icon(Icons.crop),
                        label: Text(isAr ? 'اختر وقُص الصورة الشخصية' : 'Pick & Crop Photo'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _TF(label: isAr ? 'الاسم الأول *' : 'First Name *', value: d.firstName, enabled: !locked, onChanged: (v) => upd((x) => x.firstName = v)),
                _TF(label: isAr ? 'الاسم الأوسط' : 'Middle Name', value: d.middleName, enabled: !locked, onChanged: (v) => upd((x) => x.middleName = v)),
                _TF(label: isAr ? 'اللقب *' : 'Last Name *', value: d.lastName, enabled: !locked, onChanged: (v) => upd((x) => x.lastName = v)),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: d.gender,
                        decoration: InputDecoration(labelText: isAr ? 'النوع' : 'Gender'),
                        items: [
                          DropdownMenuItem(value: 'male', child: Text(isAr ? 'ذكر' : 'Male')),
                          DropdownMenuItem(value: 'female', child: Text(isAr ? 'أنثى' : 'Female')),
                        ],
                        onChanged: locked ? null : (v) => upd((x) => x.gender = v ?? 'male'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: d.maritalStatus,
                        decoration: InputDecoration(labelText: isAr ? 'الحالة الاجتماعية' : 'Marital Status'),
                        items: [
                          DropdownMenuItem(value: 'single', child: Text(isAr ? 'أعزب/عزباء' : 'Single')),
                          DropdownMenuItem(value: 'married', child: Text(isAr ? 'متزوج/ة' : 'Married')),
                        ],
                        onChanged: locked ? null : (v) => upd((x) => x.maritalStatus = v ?? 'single'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.cake_outlined),
                  title: Text(isAr ? 'تاريخ الميلاد *' : 'Birth Date *'),
                  subtitle: Text(d.birthDate.isEmpty ? (isAr ? 'لم يُحدد' : 'Not set') : d.birthDate),
                  trailing: OutlinedButton(
                    onPressed: locked
                        ? null
                        : () async {
                            final cur = DateTime.tryParse(d.birthDate) ?? DateTime(2008, 1, 1);
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: cur,
                              firstDate: DateTime(1995),
                              lastDate: DateTime(2016),
                            );
                            if (picked != null) {
                              upd((x) => x.birthDate = picked.toIso8601String().split('T').first);
                            }
                          },
                    child: Text(isAr ? 'اختيار' : 'Pick'),
                  ),
                ),
                if (cfg != null) ...[
                  DropdownButtonFormField<String>(
                    value: cfg.countries.any((c) => c.code == d.nationalityCode) ? d.nationalityCode : 'EG',
                    decoration: InputDecoration(labelText: isAr ? 'الجنسية الأساسية *' : 'Primary Nationality *'),
                    items: cfg.countries
                        .map((c) => DropdownMenuItem(value: c.code, child: Text(isAr ? c.nameAr : c.nameEn)))
                        .toList(),
                    onChanged: locked ? null : (v) => upd((x) => x.nationalityCode = v ?? 'EG'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: d.secondNationalityCode.isEmpty ? '' : d.secondNationalityCode,
                    decoration: InputDecoration(labelText: isAr ? 'جنسية ثانية (اختياري)' : 'Second Nationality (optional)'),
                    items: [
                      DropdownMenuItem(value: '', child: Text(isAr ? 'لا يوجد' : 'None')),
                      ...cfg.countries.map((c) => DropdownMenuItem(value: c.code, child: Text(isAr ? c.nameAr : c.nameEn))),
                    ],
                    onChanged: locked ? null : (v) => upd((x) => x.secondNationalityCode = v ?? ''),
                  ),
                ],
                const SizedBox(height: 10),
                _TF(label: isAr ? 'دولة الميلاد' : 'Birth Country', value: d.birthCountry, enabled: !locked, onChanged: (v) => upd((x) => x.birthCountry = v)),
                _TF(label: isAr ? 'مدينة الميلاد' : 'Birth City', value: d.birthCity, enabled: !locked, onChanged: (v) => upd((x) => x.birthCity = v)),
                DropdownButtonFormField<String>(
                  value: d.idType,
                  decoration: InputDecoration(labelText: isAr ? 'نوع وثيقة الهوية' : 'ID Type'),
                  items: [
                    DropdownMenuItem(value: 'passport', child: Text(isAr ? 'جواز سفر' : 'Passport')),
                    DropdownMenuItem(value: 'national_id', child: Text(isAr ? 'بطاقة هوية وطنية' : 'National ID')),
                  ],
                  onChanged: locked ? null : (v) => upd((x) => x.idType = v ?? 'passport'),
                ),
                const SizedBox(height: 10),
                _TF(label: isAr ? 'رقم الهوية/الجواز (اختياري/وهمي — لا يُرسل)' : 'ID/Passport # (optional/dummy)', value: d.idNumber, enabled: !locked, onChanged: (v) => upd((x) => x.idNumber = v)),
                const Divider(height: 20),
                Text(
                  isAr ? 'حقول اختيارية حساسة (لا تدخل التقييم ولا تُسجّل)' : 'Optional sensitive fields (never scored/logged)',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.statusOptional),
                ),
                const SizedBox(height: 8),
                _TF(label: isAr ? 'الديانة (اختياري)' : 'Religion (optional)', value: d.religion, enabled: !locked, onChanged: (v) => upd((x) => x.religion = v)),
                _TF(label: isAr ? 'العرق (اختياري)' : 'Ethnicity (optional)', value: d.ethnicity, enabled: !locked, onChanged: (v) => upd((x) => x.ethnicity = v)),
                _TF(label: isAr ? 'الإعاقة (اختياري أو "لا يوجد")' : 'Disability (optional or None)', value: d.disability, enabled: !locked, onChanged: (v) => upd((x) => x.disability = v)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// --- Section 6: Family ---
class FamilySectionScreen extends ConsumerWidget {
  const FamilySectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secFamily];
    void upd(void Function(dynamic) fn) => ref.read(draftProvider.notifier).update(fn);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '6. بيانات العائلة' : '6. Family Information',
          subtitle: isAr ? 'بيانات الأم والأب والإخوة. الدخل اختياري ولا يدخل التقييم.' : 'Parents and siblings. Income is optional and never scored.',
          icon: Icons.family_restroom_outlined,
          status: status,
          isAr: isAr,
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isAr ? 'بيانات الأم' : 'Mother', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                _TF(label: isAr ? 'اسم الأم *' : 'First Name *', value: d.motherFirstName, onChanged: (v) => upd((x) => x.motherFirstName = v)),
                _TF(label: isAr ? 'لقب الأم' : 'Last Name', value: d.motherLastName, onChanged: (v) => upd((x) => x.motherLastName = v)),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(isAr ? 'على قيد الحياة' : 'Alive'), value: d.motherAlive, onChanged: (v) => upd((x) => x.motherAlive = v)),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(isAr ? 'تعمل' : 'Working'), value: d.motherWorking, onChanged: (v) => upd((x) => x.motherWorking = v)),
                if (d.motherWorking) ...[
                  _TF(label: isAr ? 'جهة العمل' : 'Employer', value: d.motherEmployer, onChanged: (v) => upd((x) => x.motherEmployer = v)),
                  _TF(label: isAr ? 'المسمى الوظيفي' : 'Job Title', value: d.motherTitle, onChanged: (v) => upd((x) => x.motherTitle = v)),
                ],
                const Divider(height: 22),
                Text(isAr ? 'بيانات الأب' : 'Father', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                _TF(label: isAr ? 'اسم الأب *' : 'First Name *', value: d.fatherFirstName, onChanged: (v) => upd((x) => x.fatherFirstName = v)),
                _TF(label: isAr ? 'لقب الأب' : 'Last Name', value: d.fatherLastName, onChanged: (v) => upd((x) => x.fatherLastName = v)),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(isAr ? 'على قيد الحياة' : 'Alive'), value: d.fatherAlive, onChanged: (v) => upd((x) => x.fatherAlive = v)),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(isAr ? 'يعمل' : 'Working'), value: d.fatherWorking, onChanged: (v) => upd((x) => x.fatherWorking = v)),
                if (d.fatherWorking) ...[
                  _TF(label: isAr ? 'جهة العمل' : 'Employer', value: d.fatherEmployer, onChanged: (v) => upd((x) => x.fatherEmployer = v)),
                  _TF(label: isAr ? 'المسمى الوظيفي' : 'Job Title', value: d.fatherTitle, onChanged: (v) => upd((x) => x.fatherTitle = v)),
                ],
                const Divider(height: 22),
                Row(
                  children: [
                    Text(isAr ? 'عدد الإخوة والأخوات: ${d.siblingsCount}' : 'Siblings: ${d.siblingsCount}'),
                    const Spacer(),
                    IconButton(onPressed: d.siblingsCount > 0 ? () => upd((x) => x.siblingsCount--) : null, icon: const Icon(Icons.remove_circle_outline)),
                    IconButton(onPressed: () => upd((x) => x.siblingsCount++), icon: const Icon(Icons.add_circle_outline)),
                  ],
                ),
                DropdownButtonFormField<String>(
                  value: d.parentsMaritalStatus,
                  decoration: InputDecoration(labelText: isAr ? 'الحالة الاجتماعية للوالدين' : 'Parents Marital Status'),
                  items: [
                    DropdownMenuItem(value: 'married', child: Text(isAr ? 'متزوجان' : 'Married')),
                    DropdownMenuItem(value: 'divorced', child: Text(isAr ? 'منفصلان' : 'Divorced')),
                    DropdownMenuItem(value: 'widowed', child: Text(isAr ? 'أحدهما متوفى' : 'Widowed')),
                  ],
                  onChanged: (v) => upd((x) => x.parentsMaritalStatus = v ?? 'married'),
                ),
                const SizedBox(height: 10),
                _TF(label: isAr ? 'دخل الأسرة (اختياري/وهمي — لا يدخل التقييم)' : 'Family Income (optional/dummy)', value: d.familyIncome, onChanged: (v) => upd((x) => x.familyIncome = v)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// --- Section 7: Contact ---
class ContactSectionScreen extends ConsumerWidget {
  const ContactSectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final cfg = ref.watch(configProvider).valueOrNull;
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secContact];
    void upd(void Function(dynamic) fn) => ref.read(draftProvider.notifier).update(fn);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '7. بيانات الاتصال' : '7. Contact Details',
          subtitle: isAr ? 'تُحفظ مشفّرة محلياً فقط ولا تُرسل لأي خدمة سحابية.' : 'Stored encrypted locally only; never sent to cloud.',
          icon: Icons.contact_phone_outlined,
          status: status,
          isAr: isAr,
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                if (cfg != null) ...[
                  DropdownButtonFormField<String>(
                    value: cfg.countries.any((c) => c.code == d.contactCountry) ? d.contactCountry : 'EG',
                    decoration: InputDecoration(labelText: isAr ? 'الدولة' : 'Country'),
                    items: cfg.countries
                        .map((c) => DropdownMenuItem(value: c.code, child: Text(isAr ? c.nameAr : c.nameEn)))
                        .toList(),
                    onChanged: (v) => upd((x) => x.contactCountry = v ?? 'EG'),
                  ),
                  const SizedBox(height: 10),
                ],
                _TF(label: isAr ? 'المدينة *' : 'City *', value: d.contactCity, onChanged: (v) => upd((x) => x.contactCity = v)),
                _TF(label: isAr ? 'الرمز البريدي' : 'Postal Code', value: d.postalCode, onChanged: (v) => upd((x) => x.postalCode = v)),
                _TF(label: isAr ? 'هاتف أرضي' : 'Landline', value: d.landline, onChanged: (v) => upd((x) => x.landline = v)),
                _TF(label: isAr ? 'موبايل (وهمي أو فعلي محلياً) *' : 'Mobile *', value: d.mobile, onChanged: (v) => upd((x) => x.mobile = v)),
                _TF(label: isAr ? 'الشارع' : 'Street', value: d.street, onChanged: (v) => upd((x) => x.street = v)),
                Row(
                  children: [
                    Expanded(child: _TF(label: isAr ? 'المبنى' : 'Building', value: d.building, onChanged: (v) => upd((x) => x.building = v))),
                    const SizedBox(width: 10),
                    Expanded(child: _TF(label: isAr ? 'الشقة' : 'Apartment', value: d.apartment, onChanged: (v) => upd((x) => x.apartment = v))),
                  ],
                ),
                _TF(label: isAr ? 'العنوان الدائم' : 'Permanent Address', value: d.permanentAddress, onChanged: (v) => upd((x) => x.permanentAddress = v)),
                _TF(label: isAr ? 'مدة الإقامة' : 'Residency Duration', value: d.residencyDuration, onChanged: (v) => upd((x) => x.residencyDuration = v)),
                _TF(label: isAr ? 'حساب تواصل اجتماعي (اختياري)' : 'Social Media (optional)', value: d.socialMedia, onChanged: (v) => upd((x) => x.socialMedia = v)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// --- Section 8: Education ---
class EducationSectionScreen extends ConsumerWidget {
  const EducationSectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final d = ref.watch(draftProvider);
    final cfg = ref.watch(configProvider).valueOrNull;
    final status = ref.watch(sectionStatusesProvider)[AppConstants.secEducation];
    final elig = ref.watch(eligibilityProvider);
    void upd(void Function(dynamic) fn) => ref.read(draftProvider.notifier).update(fn);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeaderCard(
          title: isAr ? '8. المعلومات التعليمية' : '8. Education Information',
          subtitle: isAr
              ? 'طالب السنة النهائية مؤهل بشكل مشروط بشرط التخرج قبل أغسطس وإرفاق كشف حالي وإفادة قيد.'
              : 'Final-year students are conditionally eligible (graduating before August).',
          icon: Icons.school_outlined,
          status: status,
          isAr: isAr,
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                if (cfg != null) ...[
                  DropdownButtonFormField<String>(
                    value: cfg.countries.any((c) => c.code == d.schoolCountry) ? d.schoolCountry : 'EG',
                    decoration: InputDecoration(labelText: isAr ? 'دولة المدرسة' : 'School Country'),
                    items: cfg.countries
                        .map((c) => DropdownMenuItem(value: c.code, child: Text(isAr ? c.nameAr : c.nameEn)))
                        .toList(),
                    onChanged: (v) => upd((x) => x.schoolCountry = v ?? 'EG'),
                  ),
                  const SizedBox(height: 10),
                ],
                _TF(label: isAr ? 'مدينة المدرسة' : 'School City', value: d.schoolCity, onChanged: (v) => upd((x) => x.schoolCity = v)),
                _TF(label: isAr ? 'اسم المدرسة (أو "أخرى") *' : 'School Name *', value: d.schoolName, onChanged: (v) => upd((x) => x.schoolName = v)),
                DropdownButtonFormField<String>(
                  value: d.schoolType,
                  decoration: InputDecoration(labelText: isAr ? 'نوع الثانوية' : 'High School Type'),
                  items: [
                    DropdownMenuItem(value: 'general', child: Text(isAr ? 'عام' : 'General')),
                    DropdownMenuItem(value: 'azhar', child: Text(isAr ? 'أزهري' : 'Al-Azhar')),
                    DropdownMenuItem(value: 'industrial', child: Text(isAr ? 'صناعي' : 'Industrial')),
                    DropdownMenuItem(value: 'commercial', child: Text(isAr ? 'تجاري' : 'Commercial')),
                    DropdownMenuItem(value: 'agricultural', child: Text(isAr ? 'زراعي' : 'Agricultural')),
                    DropdownMenuItem(value: 'other', child: Text(isAr ? 'أخرى' : 'Other')),
                  ],
                  onChanged: (v) => upd((x) => x.schoolType = v ?? 'general'),
                ),
                const SizedBox(height: 10),
                _TF(label: isAr ? 'الشعبة / التخصص' : 'Track', value: d.schoolTrack, onChanged: (v) => upd((x) => x.schoolTrack = v)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(isAr ? 'متخرج بالفعل؟' : 'Already graduated?'),
                  subtitle: Text(d.isGraduated
                      ? (isAr ? 'متخرج — أرفق الشهادة وكشف الدرجات' : 'Graduated — upload diploma & transcript')
                      : (isAr ? 'طالب سنة نهائية — أهلية مشروطة قبل أغسطس 2027' : 'Final-year — conditional before Aug 2027')),
                  value: d.isGraduated,
                  onChanged: (v) => upd((x) => x.isGraduated = v),
                ),
                _TF(label: isAr ? 'تاريخ البداية (YYYY-MM-DD)' : 'Start Date (YYYY-MM-DD)', value: d.eduStartDate, onChanged: (v) => upd((x) => x.eduStartDate = v)),
                _TF(
                  label: d.isGraduated
                      ? (isAr ? 'تاريخ التخرج (YYYY-MM-DD)' : 'Graduation Date (YYYY-MM-DD)')
                      : (isAr ? 'تاريخ التخرج المتوقع (قبل 2027-08-01)' : 'Expected Graduation (before 2027-08-01)'),
                  value: d.eduEndDate,
                  onChanged: (v) => upd((x) => x.eduEndDate = v),
                ),
                DropdownButtonFormField<String>(
                  value: d.gradeType,
                  decoration: InputDecoration(labelText: isAr ? 'نظام الدرجات' : 'Grading System'),
                  items: const [
                    DropdownMenuItem(value: 'percent', child: Text('نسبة مئوية (100)')),
                    DropdownMenuItem(value: 'gpa4', child: Text('معدل تراكمي (4.0)')),
                    DropdownMenuItem(value: 'out_of_20', child: Text('من 20')),
                    DropdownMenuItem(value: 'out_of_410', child: Text('من 410 (ثانوية عامة)')),
                  ],
                  onChanged: (v) {
                    final t = v ?? 'percent';
                    final max = t == 'gpa4' ? 4.0 : t == 'out_of_20' ? 20.0 : t == 'out_of_410' ? 410.0 : 100.0;
                    upd((x) {
                      x.gradeType = t;
                      x.gradeMax = max;
                    });
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _TF(
                        label: isAr ? 'الدرجة *' : 'Grade *',
                        value: d.gradeValue == 0 ? '' : d.gradeValue.toString(),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (v) => upd((x) => x.gradeValue = double.tryParse(v) ?? 0),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TF(
                        label: isAr ? 'العظمى' : 'Max',
                        value: d.gradeMax.toString(),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (v) => upd((x) => x.gradeMax = double.tryParse(v) ?? 100),
                      ),
                    ),
                  ],
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isAr
                        ? 'النسبة المئوية المحسوبة: ${d.computeGradePercent().toStringAsFixed(1)}% • حالة الأهلية الحالية: ${elig?.statusLabel(true) ?? "..."}'
                        : 'Computed %: ${d.computeGradePercent().toStringAsFixed(1)}% • Eligibility: ${elig?.statusLabel(false) ?? "..."}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ),
                _TF(label: isAr ? 'الإنجازات الأكاديمية' : 'Academic Achievements', value: d.academicAchievements, maxLines: 2, onChanged: (v) => upd((x) => x.academicAchievements = v)),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(isAr ? 'مقيد حالياً بجامعة تركية بنفس المستوى؟' : 'Enrolled in a Turkish university at same level?'),
                  value: d.currentlyEnrolledTurkishUniSameLevel,
                  onChanged: (v) => upd((x) => x.currentlyEnrolledTurkishUniSameLevel = v),
                ),
                _TF(label: isAr ? 'دراسة جامعية حالية (إن وجدت)' : 'Current university study (if any)', value: d.currentUniDetails, onChanged: (v) => upd((x) => x.currentUniDetails = v)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TF extends StatelessWidget {
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final bool enabled;
  final int maxLines;
  final TextInputType? keyboardType;

  const _TF({
    required this.label,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.maxLines = 1,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        key: ValueKey('${label}_$enabled'),
        initialValue: value,
        enabled: enabled,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label),
        onChanged: onChanged,
      ),
    );
  }
}
