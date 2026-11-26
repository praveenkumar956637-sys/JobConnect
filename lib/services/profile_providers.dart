import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_profile.dart';
import '../repositories/profile_repository.dart';
import 'user_providers.dart';

final profileRepositoryProvider =
    Provider<ProfileRepository>((ref) => ProfileRepository());

/// The signed-in user's live profile (null until one exists).
final userProfileProvider = StreamProvider.autoDispose<UserProfile?>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream<UserProfile?>.value(null);
  return ref.watch(profileRepositoryProvider).watch(uid);
});