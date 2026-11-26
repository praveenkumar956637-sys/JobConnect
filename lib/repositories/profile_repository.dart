import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile.dart';

/// Reads and writes the signed-in user's own profile (users/{uid}).
/// The Firestore rules only let a person touch their own record, and never
/// let them change role, active, email or createdAt.
class ProfileRepository {
  ProfileRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid);

  /// Live profile; null while no profile record exists yet.
  Stream<UserProfile?> watch(String uid) {
    return _doc(uid).snapshots().map(
          (snapshot) =>
              snapshot.exists ? UserProfile.fromMap(snapshot.id, snapshot.data()) : null,
        );
  }

  /// Creates a minimal profile for an account that has none (accounts made
  /// before profiles existed). Does nothing when one already exists.
  Future<void> ensureExists({
    required String uid,
    required String email,
    String? displayName,
  }) async {
    final snapshot = await _doc(uid).get();
    if (snapshot.exists) return;
    await _doc(uid).set({
      'name': (displayName ?? '').trim(),
      'email': email,
      'role': 'user',
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Called right after sign-up: stores the person's name on their new
/// profile. The app may already have created a minimal profile (it does so
/// as soon as the person is signed in), so this tries an update first and
/// creates the record only if there is none yet.
  Future<void> saveRegistration({
    required String uid,
    required String email,
    required String name,
  }) async {
    Object? lastError;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await _doc(uid).update({
          'name': name,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return;
      } catch (error) {
        lastError = error;
      }
      try {
        await _doc(uid).set({
          'name': name,
          'email': email,
          'role': 'user',
          'active': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return;
      } catch (error) {
        lastError = error;
      }
    }
    throw lastError ?? StateError('Could not save the profile.');
  }

  /// One person's profile, for admins reviewing an applicant. Null if none.
  Future<UserProfile?> getById(String uid) async {
    final snapshot = await _doc(uid).get();
    if (!snapshot.exists) return null;
    return UserProfile.fromMap(snapshot.id, snapshot.data());
  }

  /// Changes some fields of the profile. A null value removes that field.
  /// Only fields the rules allow can be sent; role, active, email and
  /// createdAt are never touched here.
  Future<void> update({
    required String uid,
    required String email,
    required Map<String, Object?> fields,
  }) async {
    await ensureExists(uid: uid, email: email);
    final data = <String, Object?>{};
    fields.forEach((key, value) {
      data[key] = value ?? FieldValue.delete();
    });
    data['updatedAt'] = FieldValue.serverTimestamp();
    await _doc(uid).update(data);
  }
}