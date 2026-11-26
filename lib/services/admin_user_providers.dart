import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_profile.dart';
import 'profile_providers.dart';

/// An applicant's profile, looked up by user id (admins only). Null when the
/// person has no profile record or it cannot be read.
final adminUserProfileProvider =
    FutureProvider.family<UserProfile?, String>((ref, uid) async {
  if (uid.isEmpty) return null;
  try {
    return await ref.watch(profileRepositoryProvider).getById(uid);
  } catch (_) {
    return null;
  }
});