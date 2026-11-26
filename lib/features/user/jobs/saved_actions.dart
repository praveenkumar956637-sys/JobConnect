import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../services/user_providers.dart';

/// Saves or unsaves a job for the signed-in user and reports failures.
Future<void> toggleSavedJob(
  BuildContext context,
  WidgetRef ref,
  String jobId, {
  required bool currentlySaved,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final uid = ref.read(uidProvider);
  if (uid == null) return;
  final repository = ref.read(savedJobRepositoryProvider);
  try {
    if (currentlySaved) {
      await repository.unsave(uid, jobId);
    } else {
      await repository.save(uid, jobId);
    }
  } catch (error) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(friendlyError(error)),
        backgroundColor: AppColors.error,
      ),
    );
  }
}