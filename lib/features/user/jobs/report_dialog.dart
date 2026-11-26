import 'package:flutter/material.dart';

import '../../../core/widgets/app_text_field.dart';
import '../../../repositories/report_repository.dart';

class ReportInput {
  const ReportInput({required this.reason, this.description});

  final ReportReason reason;
  final String? description;
}

/// Pops a [ReportInput], or null when cancelled.
class ReportDialog extends StatefulWidget {
  const ReportDialog({super.key});

  @override
  State<ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<ReportDialog> {
  final _controller = TextEditingController();
  ReportReason _reason = ReportReason.scam;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Report this job'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<ReportReason>(
              initialValue: _reason,
              isExpanded: true,
              decoration: appInputDecoration(
                  label: 'Reason', icon: Icons.flag_outlined),
              items: [
                for (final reason in ReportReason.values)
                  DropdownMenuItem<ReportReason>(
                      value: reason, child: Text(reason.label)),
              ],
              onChanged: (value) =>
                  setState(() => _reason = value ?? _reason),
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _controller,
              label: 'Details (optional)',
              icon: Icons.notes,
              maxLines: 3,
              maxLength: 500,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            ReportInput(reason: _reason, description: _controller.text),
          ),
          child: const Text('Send report'),
        ),
      ],
    );
  }
}