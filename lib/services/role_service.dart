import 'package:firebase_auth/firebase_auth.dart';

enum AppRole { admin, user }

class RoleService {
  /// Reads the role from the Firebase ID token's custom claims.
  /// Claims can only be set by a trusted server-side process, never by the app.
  /// `true` forces a token refresh so a newly assigned claim is picked up.
  Future<AppRole> getRole(User user) async {
    final result = await user.getIdTokenResult(true);
    final isAdmin = result.claims?['admin'] == true;
    return isAdmin ? AppRole.admin : AppRole.user;
  }
}
