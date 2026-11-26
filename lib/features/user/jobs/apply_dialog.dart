import 'package:flutter/material.dart';

import '../../../core/widgets/app_text_field.dart';

/// Asks the user to confirm. Pops the optional note (an empty string when
/// left blank), or null when cancelled.
class ApplyDialog extends StatefulWidget {
  const ApplyDialog({super.key, required this.jobTitle});

  final String jobTitle;

  @override
  State<ApplyDialog> createState() => _ApplyDialogState();
}

class _ApplyDialogState extends State<ApplyDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Apply for this job?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.jobTitle,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            AppTextField(
              controller: _controller,
              label: 'Note to the employer (optional)',
              icon: Icons.notes,
              maxLines: 4,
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
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}