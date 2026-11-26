import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/job.dart';
import 'user_providers.dart';

/// The 30 newest published jobs. The Home page shows the newest few and
/// picks recommendations from all of them.
final recentJobsProvider = FutureProvider.autoDispose<List<Job>>((ref) async {
  final page =
      await ref.watch(catalogRepositoryProvider).fetchPublishedJobs(limit: 30);
  return page.jobs;
});

/// Published jobs of one company.
final companyJobsProvider =
    FutureProvider.autoDispose.family<List<Job>, String>((ref, companyId) {
  return ref
      .watch(catalogRepositoryProvider)
      .fetchPublishedJobsByCompany(companyId);
});