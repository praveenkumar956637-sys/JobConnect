import 'package:cloud_firestore/cloud_firestore.dart';

/// Turns an exception into a message that is safe and clear to show a user.
String friendlyError(Object error) {
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'You do not have permission to do that.';
      case 'unavailable':
        return 'Cannot reach Firebase. Check your internet connection and try again.';
      case 'not-found':
        return 'That record no longer exists.';
      case 'failed-precondition':
        return 'This list needs a database index that may still be building. Wait a few minutes and try again.';
    }
  }
  return 'Something went wrong. Please try again.';
}