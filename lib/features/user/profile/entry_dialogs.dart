import 'package:flutter/material.dart';

import '../../../models/user_profile.dart';
import 'profile_form_logic.dart';

Future<EducationEntry?> showEducationDialog(
  BuildContext context, {
  EducationEntry? existing,
}) {
  return showDialog<EducationEntry>(
    context: context,
    builder: (_) => _EducationDialog(existing: existing),
  );
}

Future<ExperienceEntry?> showExperienceDialog(
  BuildContext context, {
  ExperienceEntry? existing,
}) {
  return showDialog<ExperienceEntry>(
    context: context,
    builder: (_) => _ExperienceDialog(existing: existing),
  );
}

class _EducationDialog extends StatefulWidget {
  const _EducationDialog({this.existing});

  final EducationEntry? existing;

  @override
  State<_EducationDialog> createState() => _EducationDialogState();
}

class _EducationDialogState extends State<_EducationDialog> {
  final _form = GlobalKey<FormState>();
  late final _degree = TextEditingController(text: widget.existing?.degree);
  late final _college = TextEditingController(text: widget.existing?.college);
  late final _year = TextEditingController(text: widget.existing?.year);

  @override
  void dispose() {
    _degree.dispose();
    _college.dispose();
    _year.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(context).pop(
      EducationEntry(
        degree: _degree.text.trim(),
        college: _college.text.trim(),
        year: _year.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add education' : 'Edit education'),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _degree,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Degree'),
                validator: (v) => validateRequired(v, 'your degree', 100),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _college,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'College'),
                validator: (v) => validateRequired(v, 'your college', 120),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _year,
                decoration: const InputDecoration(
                  labelText: 'Graduation year',
                  hintText: '2026 or Pursuing',
                ),
                validator: (v) => validateMaxLength(v, 20, 'Year'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

class _ExperienceDialog extends StatefulWidget {
  const _ExperienceDialog({this.existing});

  final ExperienceEntry? existing;

  @override
  State<_ExperienceDialog> createState() => _ExperienceDialogState();
}

class _ExperienceDialogState extends State<_ExperienceDialog> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _company = TextEditingController(text: widget.existing?.company);
  late final _duration = TextEditingController(text: widget.existing?.duration);
  late final _description =
      TextEditingController(text: widget.existing?.description);

  @override
  void dispose() {
    _title.dispose();
    _company.dispose();
    _duration.dispose();
    _description.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(context).pop(
      ExperienceEntry(
        title: _title.text.trim(),
        company: _company.text.trim(),
        duration: _duration.text.trim(),
        description: _description.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add experience' : 'Edit experience'),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Job title'),
                validator: (v) => validateRequired(v, 'the job title', 100),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _company,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Company'),
                validator: (v) => validateRequired(v, 'the company', 100),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _duration,
                decoration: const InputDecoration(
                  labelText: 'Duration',
                  hintText: 'Jan 2025 - Jun 2025',
                ),
                validator: (v) => validateMaxLength(v, 50, 'Duration'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Description'),
                validator: (v) => validateMaxLength(v, 500, 'Description'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}