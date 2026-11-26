import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/application.dart';
import '../models/job.dart';
import '../repositories/application_repository.dart';
import '../repositories/report_repository.dart';
import 'user_providers.dart';

final applicationRepositoryProvider =
    Provider<ApplicationRepository>((ref) => ApplicationRepository());

final reportRepositoryProvider =
    Provider<ReportRepository>((ref) => ReportRepository());

final myApplicationsProvider =
    StreamProvider.autoDispose<List<JobApplication>>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream.value(const <JobApplication>[]);
  return ref.watch(applicationRepositoryProvider).watchMine(uid);
});

/// A published job by id; null when it is closed, unpublished or deleted.
final jobByIdProvider =
    FutureProvider.autoDispose.family<Job?, String>((ref, id) {
  return ref.watch(catalogRepositoryProvider).getPublishedJob(id);
});