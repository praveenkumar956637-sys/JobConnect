import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../models/job.dart';
import '../../../services/application_providers.dart';
import '../../../services/user_providers.dart';
import 'apply_dialog.dart';
import 'report_dialog.dart';

void _say(ScaffoldMessengerState messenger, String text, {bool error = false}) {
  messenger.showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor: error ? AppColors.error : AppColors.success,
    ),
  );
}

bool _isPermissionDenied(Object error) =>
    error is FirebaseException && error.code == 'permission-denied';

/// Confirms, then applies to the job for the signed-in user.
Future<void> applyToJob(BuildContext context, WidgetRef ref, Job job) async {
  final messenger = ScaffoldMessenger.of(context);
  final uid = ref.read(uidProvider);
  if (uid == null) return;

  final note = await showDialog<String>(
    context: context,
    builder: (_) => ApplyDialog(jobTitle: job.title),
  );
  if (note == null) return;

  try {
    await ref
        .read(applicationRepositoryProvider)
        .apply(uid: uid, job: job, note: note);
    _say(messenger, 'Application sent. Good luck!');
  } catch (error) {
    _say(
      messenger,
      _isPermissionDenied(error)
          ? 'Could not apply. You may have already applied, or this job is no longer open.'
          : friendlyError(error),
      error: true,
    );
  }
}

/// Collects a reason, then reports the job.
Future<void> reportJob(BuildContext context, WidgetRef ref, Job job) async {
  final messenger = ScaffoldMessenger.of(context);
  final uid = ref.read(uidProvider);
  if (uid == null) return;

  final input = await showDialog<ReportInput>(
    context: context,
    builder: (_) => const ReportDialog(),
  );
  if (input == null) return;

  try {
    await ref.read(reportRepositoryProvider).report(
          uid: uid,
          jobId: job.id,
          reason: input.reason,
          description: input.description,
        );
    _say(messenger, 'Thank you. Your report was sent to the admins.');
  } catch (error) {
    _say(
      messenger,
      _isPermissionDenied(error)
          ? 'You have already reported this job.'
          : friendlyError(error),
      error: true,
    );
  }
}