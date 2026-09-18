import 'package:firebase_auth/firebase_auth.dart';

import '../error/app_exception.dart';

/// Converts Firebase-shaped exceptions into our own [AppException] union so
/// nothing above the data layer needs to import Firebase types.
AppException mapFirebaseException(Object error) {
  if (error is AppException) return error;

  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'network-request-failed':
        return const AppException.network();
      case 'user-not-found':
        return const AppException.notFound('Account');
      case 'wrong-password':
      case 'invalid-credential':
        return const AppException.validation('Incorrect email or password.');
      case 'email-already-in-use':
        return const AppException.validation(
          'This email is already registered.',
        );
      case 'weak-password':
        return const AppException.validation(
          'Password must be at least 6 characters.',
        );
      case 'invalid-email':
        return const AppException.validation('Please enter a valid email.');
      default:
        return AppException.firebase(
          error.message ?? 'Authentication failed.',
        );
    }
  }

  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return const AppException.permissionDenied();
      case 'not-found':
        return const AppException.notFound('Document');
      case 'unavailable':
        return const AppException.network();
      default:
        return AppException.firebase(error.message ?? error.code);
    }
  }

  return AppException.unexpected(error.toString());
}
