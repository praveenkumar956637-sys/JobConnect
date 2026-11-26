import 'package:firebase_auth/firebase_auth.dart';

import '../repositories/profile_repository.dart';

/// An error with a message that is safe to show to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({FirebaseAuth? auth, this.profiles})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  final ProfileRepository? profiles;

  /// Emits the signed-in user (or null) and also when the token refreshes.
  Stream<User?> get idTokenChanges => _auth.idTokenChanges();

  Future<void> signIn({required String email, required String password}) {
    return _run(
      () => _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
    );
  }

  /// Creates the account, then stores the person's name on their profile.
  /// New accounts are always ordinary users: admin rights only ever come
  /// from the admin claim, never from registration.
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    User? createdUser;
    await _run(() async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      createdUser = credential.user;
      return credential;
    });

    final user = createdUser;
    if (user == null) return;
    final cleanName = name.trim();

    // The account exists now. A problem below must not block sign-in; the
    // Home page offers "Complete your profile" if the name did not save.
    try {
      await user.updateDisplayName(cleanName);
    } catch (_) {
      // Not essential.
    }
    try {
      await (profiles ?? ProfileRepository()).saveRegistration(
        uid: user.uid,
        email: user.email ?? email.trim(),
        name: cleanName,
      );
    } catch (_) {
      // See above.
    }
  }

  Future<void> sendPasswordReset(String email) {
    return _run(() => _auth.sendPasswordResetEmail(email: email.trim()));
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> _run(Future<Object?> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(messageForCode(e.code));
    } catch (_) {
      throw const AuthFailure('Something went wrong. Please try again.');
    }
  }

  static String messageForCode(String code) {
    switch (code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'weak-password':
        return 'Choose a stronger password (at least 6 characters).';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a few minutes and try again.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled in Firebase yet.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}