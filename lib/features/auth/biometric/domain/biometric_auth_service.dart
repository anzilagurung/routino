import 'package:dartz/dartz.dart' hide Task;

import '../../../../core/error/app_exception.dart';

/// Stored email/password pair used to bootstrap a Firebase sign-in after a
/// successful biometric check.
class StoredCredentials {
  const StoredCredentials({required this.email, required this.password});
  final String email;
  final String password;
}

/// Abstracts biometric hardware + encrypted credential storage away from the
/// auth repository so nothing above depends on `local_auth` or
/// `flutter_secure_storage` directly.
abstract class BiometricAuthService {
  /// True if the device has biometric hardware AND at least one enrollment
  /// (fingerprint, face, iris). Used to decide whether to show the toggle
  /// in Settings and the biometric button on Login.
  Future<bool> canUseBiometrics();

  /// Prompts the OS biometric UI with [reason] as the sub-title.
  ///
  /// - `Right(true)` — the user authenticated successfully.
  /// - `Right(false)` — the user cancelled the prompt (silent; callers
  ///   should not show an error).
  /// - `Left(AppException)` — a real error the caller should surface (no
  ///   biometrics enrolled, lockout, hardware failure, etc.).
  Future<Either<AppException, bool>> authenticate({required String reason});

  /// Persists [email] + [password] in device-encrypted storage. Called after
  /// the user opts in to biometric login.
  Future<void> storeCredentials(StoredCredentials creds);

  /// Reads previously-stored credentials. Returns `null` when the user has
  /// never opted in or when they've since disabled biometric login.
  Future<StoredCredentials?> readCredentials();

  /// Removes stored credentials and disables biometric login. Called on
  /// sign-out and from the Settings toggle.
  Future<void> clearCredentials();

  /// Convenience — true when [readCredentials] would return a non-null value.
  Future<bool> isEnabled();

  /// One-shot flag persisted in secure storage to avoid re-prompting the
  /// "enable biometric login?" dialog on every successful sign-in.
  Future<bool> hasSeenEnrollmentPrompt();
  Future<void> markEnrollmentPromptSeen();

  /// Clears the one-shot enrollment-prompt flag so the next successful
  /// sign-in can offer biometric enrollment again. Called when the
  /// enrolled account changes (a different user signs up or in on the
  /// same device).
  Future<void> resetEnrollmentPromptSeen();
}

/// The auth repository layer wraps this in an [Either] — keeping the raw
/// service interface throw-free lets the widget layer read `bool` directly
/// where it needs a quick UI decision (e.g., "should I show the biometric
/// button?").
extension BiometricEither on BiometricAuthService {
  Future<Either<AppException, Unit>> tryStore(StoredCredentials creds) async {
    try {
      await storeCredentials(creds);
      return const Right(unit);
    } catch (e) {
      return Left(AppException.unexpected(e.toString()));
    }
  }
}
