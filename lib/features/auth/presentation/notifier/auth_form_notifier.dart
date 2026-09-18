import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/app_exception.dart';
import '../../biometric/domain/biometric_auth_service.dart';
import '../../biometric/shared/providers.dart';
import '../../shared/providers.dart';

part 'auth_form_notifier.freezed.dart';

@freezed
abstract class AuthFormState with _$AuthFormState {
  const factory AuthFormState({
    /// Email/password sign-in in progress. Drives the Sign in button's
    /// spinner. Kept separate from `authenticatingBiometric` so tapping
    /// biometric never spins the email button.
    @Default(false) bool submitting,
    /// Biometric flow in progress — either waiting for the OS prompt or
    /// the follow-up Firebase call. Drives the biometric button's spinner.
    @Default(false) bool authenticatingBiometric,
    @Default(false) bool signedIn,
    @Default(false) bool signedInViaBiometric,
    AppException? error,
    /// Set on the last successful email/password login so the UI can offer
    /// to enable biometric login going forward. Cleared once the prompt is
    /// acknowledged.
    String? lastEmailForEnrollment,
    String? lastPasswordForEnrollment,
  }) = _AuthFormState;
}

class AuthFormNotifier extends Notifier<AuthFormState> {
  @override
  AuthFormState build() => const AuthFormState();

  Future<void> signIn({required String email, required String password}) async {
    state = state.copyWith(submitting: true, error: null);
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.signInWithEmail(email: email, password: password);
    await result.fold(
      (err) async => state = state.copyWith(submitting: false, error: err),
      (_) async {
        await _clearBiometricIfAccountChanged(email);
        state = state.copyWith(
          submitting: false,
          signedIn: true,
          // Stash for the "enable biometric?" prompt on Login.
          lastEmailForEnrollment: email,
          lastPasswordForEnrollment: password,
        );
      },
    );
  }

  Future<void> signUp({required String email, required String password}) async {
    state = state.copyWith(submitting: true, error: null);
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.signUpWithEmail(email: email, password: password);
    await result.fold(
      (err) async => state = state.copyWith(submitting: false, error: err),
      (_) async {
        await _clearBiometricIfAccountChanged(email);
        state = state.copyWith(
          submitting: false,
          signedIn: true,
          lastEmailForEnrollment: email,
          lastPasswordForEnrollment: password,
        );
      },
    );
  }

  /// If biometric was enrolled for a different account, wipe it so the new
  /// user starts biometric-disabled. Resetting the prompt-seen flag lets the
  /// enrollment dialog reappear for this new user on the current sign-in.
  Future<void> _clearBiometricIfAccountChanged(String newEmail) async {
    final biometric = ref.read(biometricAuthServiceProvider);
    final existing = await biometric.readCredentials();
    if (existing == null) return;
    // Normalize before comparing — same Firebase account across capitalization
    // or whitespace variation must not trip a false "account changed" wipe.
    if (existing.email.trim().toLowerCase() ==
        newEmail.trim().toLowerCase()) {
      return;
    }
    await biometric.clearCredentials();
    await biometric.resetEnrollmentPromptSeen();
    ref.invalidate(biometricEnabledProvider);
  }

  /// Prompts biometrics; on success, retrieves stored credentials and signs
  /// into Firebase with them. If any step fails, surfaces an error so the
  /// user can fall back to email/password.
  Future<void> signInWithBiometric() async {
    // Deliberately does NOT flip `submitting` — that flag is reserved for
    // the email/password path. Otherwise the Sign in button would spin
    // while the biometric OS prompt is up, which is confusing (biometric
    // is a separate flow with its own affordance).
    state = state.copyWith(authenticatingBiometric: true, error: null);
    final biometric = ref.read(biometricAuthServiceProvider);

    final creds = await biometric.readCredentials();
    if (creds == null) {
      state = state.copyWith(
        authenticatingBiometric: false,
        error: const AppException.validation(
          'Biometric sign-in is not set up yet. Sign in with email once to enable it.',
        ),
      );
      return;
    }

    final authResult =
        await biometric.authenticate(reason: 'Sign in to Routino');
    final proceed = authResult.fold(
      (err) {
        // Real biometric error (not enrolled, locked out, hardware issue) —
        // surface it so the user knows why the prompt failed.
        state = state.copyWith(authenticatingBiometric: false, error: err);
        return false;
      },
      (ok) {
        // Right(false) is a user cancellation — silent, no error.
        if (!ok) state = state.copyWith(authenticatingBiometric: false);
        return ok;
      },
    );
    if (!proceed) return;

    final repo = ref.read(authRepositoryProvider);
    final result = await repo.signInWithEmail(
      email: creds.email,
      password: creds.password,
    );
    await result.fold(
      (err) async {
        // Stored credentials are stale (password changed, account deleted,
        // etc.) — wipe them so the user can re-enroll cleanly next login.
        final isCredentialError = err.maybeWhen(
          validation: (_) => true,
          notFound: (_) => true,
          orElse: () => false,
        );
        if (isCredentialError) {
          await biometric.clearCredentials();
          ref.invalidate(biometricEnabledProvider);
        }
        state = state.copyWith(authenticatingBiometric: false, error: err);
      },
      (_) async => state = state.copyWith(
        authenticatingBiometric: false,
        signedIn: true,
        signedInViaBiometric: true,
      ),
    );
  }

  /// Persists the last email/password pair into biometric-protected storage.
  /// Called from the "Enable biometric login?" dialog on the Login screen
  /// after a successful sign-in, or from the Settings toggle.
  Future<bool> enableBiometricWithLastCredentials() async {
    final email = state.lastEmailForEnrollment;
    final password = state.lastPasswordForEnrollment;
    if (email == null || password == null) return false;
    final biometric = ref.read(biometricAuthServiceProvider);
    await biometric.storeCredentials(
      StoredCredentials(email: email, password: password),
    );
    // Refresh downstream providers watching enrollment state.
    ref.invalidate(biometricEnabledProvider);
    return true;
  }

  Future<void> disableBiometric() async {
    await ref.read(biometricAuthServiceProvider).clearCredentials();
    ref.invalidate(biometricEnabledProvider);
  }

  /// Marks the one-shot enrollment prompt as seen so we don't ask again.
  Future<void> markEnrollmentPromptSeen() =>
      ref.read(biometricAuthServiceProvider).markEnrollmentPromptSeen();

  void reset() => state = const AuthFormState();
}

final authFormNotifierProvider =
    NotifierProvider<AuthFormNotifier, AuthFormState>(AuthFormNotifier.new);
