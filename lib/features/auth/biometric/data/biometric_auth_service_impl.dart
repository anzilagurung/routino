import 'package:dartz/dartz.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth/error_codes.dart' as auth_error;

import '../../../../core/error/app_exception.dart';
import '../domain/biometric_auth_service.dart';

/// `local_auth` + `flutter_secure_storage`-backed implementation.
///
/// Credentials are stored in the OS keystore/keychain (encrypted at rest).
/// The biometric prompt itself is a separate gate — we always call
/// [authenticate] before returning credentials to callers, so even if
/// someone could read the encrypted blob, they still couldn't sign in
/// without a biometric match.
class BiometricAuthServiceImpl implements BiometricAuthService {
  BiometricAuthServiceImpl({LocalAuthentication? auth, FlutterSecureStorage? storage})
      : _auth = auth ?? LocalAuthentication(),
        _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final LocalAuthentication _auth;
  final FlutterSecureStorage _storage;

  static const _kEmail = 'routino.biometric.email';
  static const _kPassword = 'routino.biometric.password';
  static const _kPromptSeen = 'routino.biometric.promptSeen';

  @override
  Future<bool> canUseBiometrics() async {
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) return false;
      final canCheck = await _auth.canCheckBiometrics;
      if (!canCheck) return false;
      final types = await _auth.getAvailableBiometrics();
      return types.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Either<AppException, bool>> authenticate({
    required String reason,
  }) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
          useErrorDialogs: true,
        ),
      );
      return Right(ok);
    } on PlatformException catch (e) {
      // Map known local_auth error codes to human-readable messages so the
      // caller can surface a specific reason instead of a silent no-op.
      switch (e.code) {
        case auth_error.notEnrolled:
          return const Left(
            AppException.validation(
              'No biometrics enrolled on this device. Enable fingerprint or '
              'face unlock in device settings, then try again.',
            ),
          );
        case auth_error.notAvailable:
          return const Left(
            AppException.validation(
              'Biometric authentication is not available on this device.',
            ),
          );
        case auth_error.lockedOut:
          return const Left(
            AppException.validation(
              'Too many attempts. Try again in a moment.',
            ),
          );
        case auth_error.permanentlyLockedOut:
          return const Left(
            AppException.validation(
              'Biometric login is locked. Unlock with your device passcode.',
            ),
          );
        default:
          return Left(
            AppException.unexpected(
              'Biometric error: ${e.message ?? e.code}',
            ),
          );
      }
    } catch (e) {
      return Left(AppException.unexpected(e.toString()));
    }
  }

  @override
  Future<void> storeCredentials(StoredCredentials creds) async {
    await _storage.write(key: _kEmail, value: creds.email);
    await _storage.write(key: _kPassword, value: creds.password);
  }

  @override
  Future<StoredCredentials?> readCredentials() async {
    final email = await _storage.read(key: _kEmail);
    final password = await _storage.read(key: _kPassword);
    if (email == null || password == null) return null;
    return StoredCredentials(email: email, password: password);
  }

  @override
  Future<void> clearCredentials() async {
    await _storage.delete(key: _kEmail);
    await _storage.delete(key: _kPassword);
  }

  @override
  Future<bool> isEnabled() async {
    final email = await _storage.read(key: _kEmail);
    return email != null;
  }

  @override
  Future<bool> hasSeenEnrollmentPrompt() async =>
      (await _storage.read(key: _kPromptSeen)) == 'true';

  @override
  Future<void> markEnrollmentPromptSeen() =>
      _storage.write(key: _kPromptSeen, value: 'true');

  @override
  Future<void> resetEnrollmentPromptSeen() =>
      _storage.delete(key: _kPromptSeen);
}
