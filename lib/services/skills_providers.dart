import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/skills_repository.dart';
import 'user_providers.dart';

final skillsRepositoryProvider =
    Provider<SkillsRepository>((ref) => SkillsRepository());

/// The signed-in user's skills. Call ref.invalidate(mySkillsProvider)
/// after saving to reload it.
final mySkillsProvider = FutureProvider.autoDispose<List<String>>((ref) async {
  final uid = ref.watch(uidProvider);
  if (uid == null) return <String>[];
  return ref.watch(skillsRepositoryProvider).load(uid);
});