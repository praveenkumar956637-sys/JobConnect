import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/interview.dart';
import '../repositories/interview_repository.dart';
import 'user_providers.dart';

final interviewRepositoryProvider =
    Provider<InterviewRepository>((ref) => InterviewRepository());

final interviewStatsRepositoryProvider =
    Provider<InterviewStatsRepository>((ref) => InterviewStatsRepository());

final interviewQuestionsProvider =
    FutureProvider.autoDispose<List<InterviewQuestion>>(
  (ref) => ref.watch(interviewRepositoryProvider).load(),
);

/// Saved results for one category. Call ref.invalidate(...) after saving.
final interviewStatsProvider =
    FutureProvider.autoDispose.family<QuizStats, String>((ref, category) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Future.value(const QuizStats());
  return ref.watch(interviewStatsRepositoryProvider).load(uid, category);
});