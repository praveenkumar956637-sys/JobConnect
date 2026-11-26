import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/feedback_item.dart';
import 'feedback_providers.dart';

/// All feedback, newest first (admins only).
final adminFeedbackProvider = StreamProvider.autoDispose<List<FeedbackItem>>((ref) {
  return ref.watch(feedbackRepositoryProvider).watchAll();
});

/// The number on the dashboard's Feedback tile.
final newFeedbackCountProvider = FutureProvider.autoDispose<int>((ref) {
  return ref.watch(feedbackRepositoryProvider).countNew();
});