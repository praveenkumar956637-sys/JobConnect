import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/roadmap.dart';
import '../repositories/roadmap_repository.dart';
import 'user_providers.dart';

final roadmapRepositoryProvider =
    Provider<RoadmapRepository>((ref) => RoadmapRepository());

final roadmapProgressRepositoryProvider =
    Provider<RoadmapProgressRepository>((ref) => RoadmapProgressRepository());

final roadmapsProvider = FutureProvider.autoDispose<List<Roadmap>>(
  (ref) => ref.watch(roadmapRepositoryProvider).load(),
);

/// Ticked step ids for one roadmap. Call ref.invalidate(...) after saving.
final roadmapProgressProvider =
    FutureProvider.autoDispose.family<Set<String>, String>((ref, roadmapId) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Future.value(<String>{});
  return ref.watch(roadmapProgressRepositoryProvider).load(uid, roadmapId);
});