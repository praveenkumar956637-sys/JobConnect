import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/skills.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_primary_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../models/company.dart';
import '../../../models/job.dart';
import '../../../services/providers.dart';

const int _maxSalary = 100000000;

String? _validateSkills(String? value) {
  final skills = parseSkills(value ?? '');
  if (skills.isEmpty) return 'Enter at least one skill';
  if (skills.length > 30) return 'Use at most 30 skills';
  if (skills.any((s) => s.length > 40)) {
    return 'Each skill must be at most 40 characters';
  }
  return null;
}

/// Empty is fine. Otherwise a whole number between 1 and 100,000,000.
String? _validateSalary(String? value) {
  final text = (value ?? '').replaceAll(',', '').trim();
  if (text.isEmpty) return null;
  final amount = int.tryParse(text);
  if (amount == null || amount <= 0 || amount > _maxSalary) {
    return 'Enter a whole number';
  }
  return null;
}

int? _parseSalary(String value) {
  final text = value.replaceAll(',', '').trim();
  return text.isEmpty ? null : int.tryParse(text);
}

/// Add a new job, or edit an existing one when [job] is given.
class JobFormScreen extends ConsumerStatefulWidget {
  const JobFormScreen({super.key, this.job});

  final Job? job;

  @override
  ConsumerState<JobFormScreen> createState() => _JobFormScreenState();
}

class _JobFormScreenState extends ConsumerState<JobFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _responsibilities;
  late final TextEditingController _location;
  late final TextEditingController _experience;
  late final TextEditingController _skills;
  late final TextEditingController _salaryMin;
  late final TextEditingController _salaryMax;
  String? _companyId;
  late WorkArrangement _workArrangement;
  late EmploymentType _employmentType;
  late JobStatus _status;
  late bool _isDemo;

  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.job != null;

  @override
  void initState() {
    super.initState();
    final j = widget.job;
    _title = TextEditingController(text: j?.title ?? '');
    _description = TextEditingController(text: j?.description ?? '');
    _responsibilities =
        TextEditingController(text: (j?.responsibilities ?? []).join('\n'));
    _location = TextEditingController(text: j?.location ?? '');
    _experience = TextEditingController(text: j?.experienceRequired ?? '');
    _skills = TextEditingController(text: (j?.requiredSkills ?? []).join(', '));
    _salaryMin =
        TextEditingController(text: j?.salaryMin?.round().toString() ?? '');
    _salaryMax =
        TextEditingController(text: j?.salaryMax?.round().toString() ?? '');
    _companyId = (j == null || j.companyId.isEmpty) ? null : j.companyId;
    _workArrangement = j?.workArrangement ?? WorkArrangement.onsite;
    _employmentType = j?.employmentType ?? EmploymentType.fullTime;
    _status = j?.status ?? JobStatus.draft;
    _isDemo = j?.isDemo ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _responsibilities.dispose();
    _location.dispose();
    _experience.dispose();
    _skills.dispose();
    _salaryMin.dispose();
    _salaryMax.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final min = _parseSalary(_salaryMin.text);
    final max = _parseSalary(_salaryMax.text);
    if (min != null && max != null && min > max) {
      setState(() => _error = 'Minimum salary cannot be higher than maximum.');
      return;
    }

    final responsibilities = _responsibilities.text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (responsibilities.length > 20) {
      setState(() => _error = 'Use at most 20 responsibilities.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final repository = ref.read(jobRepositoryProvider);
    final draft = Job(
      id: widget.job?.id ?? '',
      companyId: _companyId ?? '',
      title: _title.text.trim(),
      description: _description.text.trim(),
      responsibilities: responsibilities,
      location: _location.text.trim(),
      workArrangement: _workArrangement,
      employmentType: _employmentType,
      salaryMin: min,
      salaryMax: max,
      requiredSkills: parseSkills(_skills.text),
      experienceRequired: _experience.text.trim(),
      status: _status,
      isDemo: _isDemo,
    );

    try {
      if (_isEdit) {
        await repository.update(draft);
      } else {
        await repository.create(draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _companyField(AsyncValue<List<Company>> companies) {
    return companies.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Row(
        children: [
          Expanded(
            child: Text(
              friendlyError(error),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(adminCompaniesProvider),
            child: const Text('Retry'),
          ),
        ],
      ),
      data: (list) {
        if (list.isEmpty) {
          return const Text(
            'There are no companies yet. Add a company first, then come back to add a job.',
            style: TextStyle(color: AppColors.error),
          );
        }
        final selected = list.any((c) => c.id == _companyId) ? _companyId : null;
        return DropdownButtonFormField<String>(
          initialValue: selected,
          isExpanded: true,
          decoration: appInputDecoration(
            label: 'Company',
            icon: Icons.business_outlined,
          ),
          items: [
            for (final company in list)
              DropdownMenuItem<String>(
                value: company.id,
                child: Text(company.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          validator: (value) => value == null ? 'Choose a company' : null,
          onChanged: _saving ? null : (value) => setState(() => _companyId = value),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final companies = ref.watch(adminCompaniesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit job' : 'Add job')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _companyField(companies),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _title,
                      label: 'Job title',
                      icon: Icons.title,
                      enabled: !_saving,
                      maxLength: 150,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          Validators.requiredText(v, 'a job title', max: 150),
                    ),
                    const SizedBox(height: 8),
                    AppTextField(
                      controller: _description,
                      label: 'Description',
                      icon: Icons.notes_outlined,
                      enabled: !_saving,
                      maxLines: 5,
                      maxLength: 6000,
                      textCapitalization: TextCapitalization.sentences,
                      validator: (v) => Validators.requiredText(
                          v, 'a description', max: 6000),
                    ),
                    const SizedBox(height: 8),
                    AppTextField(
                      controller: _responsibilities,
                      label: 'Responsibilities (optional)',
                      icon: Icons.list_alt_outlined,
                      enabled: !_saving,
                      maxLines: 4,
                      helperText: 'One responsibility per line.',
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _location,
                      label: 'Location',
                      icon: Icons.place_outlined,
                      enabled: !_saving,
                      maxLength: 120,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          Validators.requiredText(v, 'a location', max: 120),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<WorkArrangement>(
                      initialValue: _workArrangement,
                      isExpanded: true,
                      decoration: appInputDecoration(
                        label: 'Work arrangement',
                        icon: Icons.home_work_outlined,
                      ),
                      items: [
                        for (final item in WorkArrangement.values)
                          DropdownMenuItem<WorkArrangement>(
                            value: item,
                            child: Text(item.label),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) => setState(
                                () => _workArrangement = value ?? _workArrangement,
                              ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<EmploymentType>(
                      initialValue: _employmentType,
                      isExpanded: true,
                      decoration: appInputDecoration(
                        label: 'Employment type',
                        icon: Icons.badge_outlined,
                      ),
                      items: [
                        for (final item in EmploymentType.values)
                          DropdownMenuItem<EmploymentType>(
                            value: item,
                            child: Text(item.label),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) => setState(
                                () => _employmentType = value ?? _employmentType,
                              ),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _experience,
                      label: 'Experience required',
                      icon: Icons.school_outlined,
                      enabled: !_saving,
                      maxLength: 80,
                      helperText: 'For example: Fresher, 0-1 years, 2+ years',
                      textInputAction: TextInputAction.next,
                      validator: (v) => Validators.requiredText(
                          v, 'the experience required', max: 80),
                    ),
                    const SizedBox(height: 8),
                    AppTextField(
                      controller: _skills,
                      label: 'Required skills',
                      icon: Icons.psychology_outlined,
                      enabled: !_saving,
                      maxLines: 2,
                      helperText: 'Separate skills with commas: Flutter, Dart, Firebase',
                      validator: _validateSkills,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AppTextField(
                            controller: _salaryMin,
                            label: 'Min salary (\u20B9)',
                            icon: Icons.currency_rupee,
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            validator: _validateSalary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppTextField(
                            controller: _salaryMax,
                            label: 'Max salary (\u20B9)',
                            icon: Icons.currency_rupee,
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            validator: _validateSalary,
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 4, left: 4),
                      child: Text(
                        'Per year, optional. Leave empty if the salary is not known.',
                        style: TextStyle(
                            color: AppColors.secondaryText, fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<JobStatus>(
                      initialValue: _status,
                      isExpanded: true,
                      decoration: appInputDecoration(
                        label: 'Status',
                        icon: Icons.flag_outlined,
                      ),
                      items: [
                        for (final item in JobStatus.values)
                          DropdownMenuItem<JobStatus>(
                            value: item,
                            child: Text(item.label),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _status = value ?? _status),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Demo / sample job'),
                      subtitle: const Text(
                        'Marks this as sample data, not a real vacancy.',
                      ),
                      value: _isDemo,
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _isDemo = value),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0x1ADC2626),
                          borderRadius: BorderRadius.circular(AppTheme.radius),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    AppPrimaryButton(
                      label: _isEdit ? 'Save changes' : 'Add job',
                      isLoading: _saving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}