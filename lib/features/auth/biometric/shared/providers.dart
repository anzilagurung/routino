import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/biometric_auth_service_impl.dart';
import '../domain/biometric_auth_service.dart';

final biometricAuthServiceProvider = Provider<BiometricAuthService>(
  (ref) => BiometricAuthServiceImpl(),
);

/// True when the device has biometric hardware + enrollments. Recomputed
/// once per app session (cached by Riverpod). If a user enrolls a new
/// fingerprint mid-session, `ref.invalidate(biometricAvailableProvider)`
/// refreshes it.
final biometricAvailableProvider = FutureProvider<bool>(
  (ref) => ref.watch(biometricAuthServiceProvider).canUseBiometrics(),
);

/// True when the user has previously stored credentials for biometric
/// sign-in. Drives whether the biometric button appears on Login and
/// whether the Settings toggle is on.
final biometricEnabledProvider = FutureProvider<bool>(
  (ref) => ref.watch(biometricAuthServiceProvider).isEnabled(),
);
