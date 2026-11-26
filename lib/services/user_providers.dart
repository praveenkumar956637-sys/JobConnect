import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/company.dart';
import '../models/job.dart';
import '../repositories/catalog_repository.dart';
import '../repositories/saved_job_repository.dart';

final catalogRepositoryProvider =
    Provider<CatalogRepository>((ref) => CatalogRepository());

final savedJobRepositoryProvider =
    Provider<SavedJobRepository>((ref) => SavedJobRepository());

/// The signed-in user's id. Auto-disposed so a different account that signs
/// in later never sees the previous account's data.
final uidProvider = Provider.autoDispose<String?>(
  (ref) => FirebaseAuth.instance.currentUser?.uid,
);

final publishedCompaniesProvider = FutureProvider.autoDispose<List<Company>>(
  (ref) => ref.watch(catalogRepositoryProvider).fetchPublishedCompanies(),
);

final savedJobIdsProvider = StreamProvider.autoDispose<Set<String>>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream.value(<String>{});
  return ref.watch(savedJobRepositoryProvider).watchIds(uid);
});

/// The saved jobs that are still published (closed ones quietly drop out).
final savedJobsProvider = FutureProvider.autoDispose<List<Job>>((ref) async {
  final ids = await ref.watch(savedJobIdsProvider.future);
  final repository = ref.watch(catalogRepositoryProvider);
  final limited = ids.take(50).toList();
  final loaded = await Future.wait(limited.map(repository.getPublishedJob));
  final jobs = loaded.whereType<Job>().toList()
    ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  return jobs;
});