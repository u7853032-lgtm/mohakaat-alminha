import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';
import '../services/eligibility_engine.dart';
import '../widgets/common_widgets.dart';
import 'auth_screen.dart';

class EligibilityScreen extends ConsumerStatefulWidget {
  const EligibilityScreen({super.key});

  @override
  ConsumerState<EligibilityScreen> createState() => _EligibilityScreenState();
}

class _EligibilityScreenState extends ConsumerState<EligibilityScreen> {
  String _nationality = 'EG';
  bool _formerTurkish = false;
  DateTime _birthDate = DateTime(2008, 6, 15);
  String _level = 'bachelor';
  final _gradeCtrl = TextEditingController(text: '88');
  String _major = 'computer_engineering';
  bool _enrolledInTurkey = false;
  bool _isGraduated = false;
  DateTime _expectedGrad = DateTime(2027, 6, 20);
  EligibilityResult? _result;

  @override
  void dispose() {
    _gradeCtrl.dispose();
    super.dispose();
  }

  void _check() {
    final cfg = ref.read(configProvider).valueOrNull;
    if (cfg == null) return;
    final grade = double.tryParse(_gradeCtrl.text.trim()) ?? 0;
    final res = EligibilityEngine.evaluate(
      rules: cfg.eligibility,
      nationalityCode: _nationality,
      isFormerTurkishCitizen: _formerTurkish,
      birthDate: _birthDate,
      gradePercent: grade,
      targetMajorTrack: _major,
      enrolledInTurkishUniSameLevel: _enrolledInTurkey,
      isGraduated: _isGraduated,
      expectedGraduationDate: _expectedGrad,
      hasEnrollmentProof: true,
      hasCurrentTranscript: true,
    );
    setState(() => _result = res);
  }

  Future<void> _pickDate(bool isDob) async {
    final initial = isDob ? _birthDate : _expectedGrad;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: isDob ? DateTime(1995) : DateTime(2026),
      lastDate: isDob ? DateTime(2015) : DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        if (isDob) {
          _birthDate = picked;
        } else {
          _expectedGrad = picked;
        }
      });
    }
  }

  Color _resColor(EligibilityStatus s) {
    switch (s) {
      case EligibilityStatus.eligible:
        return AppColors.statusComplete;
      case EligibilityStatus.conditional:
        return AppColors.statusOptional;
      case EligibilityStatus.humanReview:
        return AppColors.statusReview;
      case EligibilityStatus.ineligible:
        return AppColors.statusMissing;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final cfg = ref.watch(configProvider).valueOrNull;
    if (cfg == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'فحص الأهلية الأولي' : 'Eligibility Check')),
      body: Column(
        children: [
          DisclaimerBanner(isArabic: isAr),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SectionHeaderCard(
                  title: isAr ? 'هل أنا مؤهل للمنحة؟' : 'Am I eligible?',
                  subtitle: isAr
                      ? 'يفحص العمر (<21)، المعدل (70% أو 90% للطبي)، الجنسية، والقيد الحالي بجامعة تركية.'
                      : 'Checks age (<21), GPA (70% or 90% medical), nationality, and Turkish university enrollment.',
                  icon: Icons.fact_check_outlined,
                  isAr: isAr,
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          value: _nationality,
                          decoration: InputDecoration(labelText: isAr ? 'الجنسية' : 'Nationality'),
                          items: cfg.countries
                              .map((c) => DropdownMenuItem(
                                    value: c.code,
                                    child: Text(isAr ? '${c.nameAr} (${c.code})' : '${c.nameEn} (${c.code})'),
                                  ))
                              .toList(),
                          onChanged: (v) => setState(() => _nationality = v ?? 'EG'),
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(isAr ? 'هل فقدت الجنسية التركية سابقاً؟' : 'Former Turkish citizen?'),
                          value: _formerTurkish,
                          onChanged: (v) => setState(() => _formerTurkish = v),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.cake_outlined),
                          title: Text(isAr ? 'تاريخ الميلاد' : 'Date of birth'),
                          subtitle: Text(_birthDate.toIso8601String().split('T').first),
                          trailing: OutlinedButton(
                            onPressed: () => _pickDate(true),
                            child: Text(isAr ? 'تغيير' : 'Pick'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: _level,
                          decoration: InputDecoration(labelText: isAr ? 'المستوى المستهدف' : 'Target Level'),
                          items: [
                            DropdownMenuItem(value: 'bachelor', child: Text(isAr ? 'بكالوريوس (المدعوم بهذا المحاكي)' : 'Bachelor (Supported here)')),
                          ],
                          onChanged: (v) => setState(() => _level = v ?? 'bachelor'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _gradeCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: isAr ? 'المعدل المئوي (%)' : 'Grade Percentage (%)',
                            suffixText: '%',
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _major,
                          decoration: InputDecoration(labelText: isAr ? 'التخصص المرغوب' : 'Target Major'),
                          items: cfg.trackLabels.keys
                              .map((k) => DropdownMenuItem(value: k, child: Text(cfg.trackLabel(k, isAr))))
                              .toList(),
                          onChanged: (v) => setState(() => _major = v ?? 'computer_engineering'),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(isAr ? 'مقيد حالياً بجامعة تركية بنفس المستوى؟' : 'Enrolled in Turkish university (same level)?'),
                          value: _enrolledInTurkey,
                          onChanged: (v) => setState(() => _enrolledInTurkey = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(isAr ? 'متخرج بالفعل من الثانوية؟' : 'Already graduated high school?'),
                          subtitle: Text(_isGraduated
                              ? (isAr ? 'نعم' : 'Yes')
                              : (isAr ? 'طالب سنة نهائية (أهلية مشروطة)' : 'Final-year student (conditional)')),
                          value: _isGraduated,
                          onChanged: (v) => setState(() => _isGraduated = v),
                        ),
                        if (!_isGraduated)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.event_outlined),
                            title: Text(isAr ? 'تاريخ التخرج المتوقع' : 'Expected graduation date'),
                            subtitle: Text(_expectedGrad.toIso8601String().split('T').first),
                            trailing: OutlinedButton(
                              onPressed: () => _pickDate(false),
                              child: Text(isAr ? 'تغيير' : 'Pick'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _check,
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(isAr ? 'اعرض نتيجة الأهلية' : 'Check Eligibility'),
                  style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                ),
                if (_result != null) ...[
                  const SizedBox(height: 14),
                  Card(
                    color: _resColor(_result!.status).withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.verified_user_outlined, color: _resColor(_result!.status)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _result!.statusLabel(isAr),
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: _resColor(_result!.status),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isAr
                                ? 'العمر المرجعي: ${_result!.ageAtReference} سنة • الحد الأدنى للمعدل: ${_result!.requiredMinGrade.toStringAsFixed(0)}%'
                                : 'Reference age: ${_result!.ageAtReference} • Min GPA: ${_result!.requiredMinGrade.toStringAsFixed(0)}%',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          const Divider(height: 16),
                          ...(isAr ? _result!.reasonsAr : _result!.reasonsEn).map(
                            (r) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('• '),
                                  Expanded(child: Text(r, style: const TextStyle(fontSize: 13))),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () {
                              ref.read(draftProvider.notifier).update((d) {
                                d.nationalityCode = _nationality;
                                d.isFormerTurkishCitizen = _formerTurkish;
                                d.birthDate = _birthDate.toIso8601String().split('T').first;
                                d.gradeType = 'percent';
                                d.gradeValue = double.tryParse(_gradeCtrl.text.trim()) ?? 0;
                                d.gradeMax = 100;
                                d.targetMajorTrack = _major;
                                d.currentlyEnrolledTurkishUniSameLevel = _enrolledInTurkey;
                                d.isGraduated = _isGraduated;
                                d.eduEndDate = _expectedGrad.toIso8601String().split('T').first;
                              }, immediate: true);
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(builder: (_) => const AuthScreen()),
                              );
                            },
                            icon: const Icon(Icons.arrow_forward),
                            label: Text(isAr ? 'احفظ القيم وانتقل لإنشاء حساب محلي' : 'Save & proceed to local account'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
