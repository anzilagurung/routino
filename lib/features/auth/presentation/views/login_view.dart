import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/routes/app_routes.dart';
import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/presentation/widgets/app_snackbar.dart';
import '../../../../core/utils/validators.dart';
import '../../biometric/shared/providers.dart';
import '../notifier/auth_form_notifier.dart';

class LoginView extends ConsumerStatefulWidget {
  const LoginView({super.key});

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(authFormNotifierProvider.notifier).signIn(
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
  }

  Future<void> _submitBiometric() async {
    await ref.read(authFormNotifierProvider.notifier).signInWithBiometric();
  }

  /// After a successful email/password sign-in, if biometric is available
  /// and not yet enrolled, offer to enable it. One-shot per install —
  /// tracked via `hasSeenEnrollmentPrompt` in secure storage.
  Future<void> _maybeOfferEnrollment(BuildContext context) async {
    final biometric = ref.read(biometricAuthServiceProvider);
    if (await biometric.hasSeenEnrollmentPrompt()) return;
    if (!await biometric.canUseBiometrics()) return;
    if (await biometric.isEnabled()) return;
    if (!context.mounted) return;

    final enable = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign in with biometrics next time?'),
        content: const Text(
          'Enable fingerprint or face unlock so you can skip typing your '
          'password on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Enable'),
          ),
        ],
      ),
    );
    // Whatever they picked, don't ask again.
    await ref.read(authFormNotifierProvider.notifier).markEnrollmentPromptSeen();
    if (enable != true) return;
    await ref
        .read(authFormNotifierProvider.notifier)
        .enableBiometricWithLastCredentials();
    if (!context.mounted) return;
    AppSnackbar.showSuccess(context, 'Biometric sign-in enabled');
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authFormNotifierProvider, (prev, next) async {
      if (next.error != null && next.error != prev?.error) {
        AppSnackbar.showError(context, next.error!.displayMessage);
      }
      if (next.signedIn && !(prev?.signedIn ?? false)) {
        // Only offer enrollment when they typed in credentials (biometric
        // sign-in flow already has them stored).
        if (!next.signedInViaBiometric) {
          await _maybeOfferEnrollment(context);
        }
        if (!context.mounted) return;
        // Yield across the microtask queue before mounting Home. Firebase's
        // authStateChanges emission and the downstream provider chain
        // (currentUserIdProvider → categoryRepositoryProvider →
        // categorySeederProvider) are still draining right after biometric
        // login; navigating immediately makes HomeView.build's ref.watch
        // race with that flush and trip "setState during build". A single
        // post-frame callback (the previous fix) doesn't cover the biometric
        // path — Future.delayed(Duration.zero) schedules a Timer(0), which
        // fires only after the microtask queue is empty.
        await Future<void>.delayed(Duration.zero);
        if (!context.mounted) return;
        Navigator.of(context)
            .pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
      }
    });

    final state = ref.watch(authFormNotifierProvider);
    final biometricAvailable =
        ref.watch(biometricAvailableProvider).value ?? false;
    final biometricEnabled =
        ref.watch(biometricEnabledProvider).value ?? false;
    final showBiometricButton = biometricAvailable && biometricEnabled;

    return Scaffold(
      backgroundColor: scaffoldBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 24),
                Center(
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [primarySoft, primaryContainer],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    padding: const EdgeInsets.all(18),
                    child: Image.asset('assets/logo.png'),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'Welcome back',
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(color: textPrimary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Sign in to ${AppConfig.appName}',
                  style: const TextStyle(
                    color: textSecondary,
                    fontSize: 15,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),

                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.mail_outline, color: textSecondary),
                  ),
                  validator: Validators.email,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(
                      Icons.lock_outline_rounded,
                      color: textSecondary,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: textMuted,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: Validators.password,
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  // Disabled while EITHER flow runs (prevents double-tap
                  // racing biometric), but only spins for its OWN flow.
                  // Tapping biometric must not make this button look busy —
                  // biometric has its own visible affordance.
                  onPressed: (state.submitting || state.authenticatingBiometric)
                      ? null
                      : _submit,
                  child: state.submitting
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text('Sign in'),
                ),

                if (showBiometricButton) ...[
                  const SizedBox(height: 20),
                  const _OrDivider(),
                  const SizedBox(height: 20),
                  _BiometricButton(
                    authenticating: state.authenticatingBiometric,
                    disabled: state.submitting || state.authenticatingBiometric,
                    onTap: _submitBiometric,
                  ),
                ],

                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      "Don't have an account?",
                      style: TextStyle(color: textSecondary, fontSize: 14),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.of(context).pushNamed(AppRoutes.signup),
                      child: const Text('Sign up'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Large, primary-styled biometric CTA. Renders above the email/password
/// form when the user has previously opted in to biometric sign-in on
/// this device.
class _BiometricButton extends StatelessWidget {
  const _BiometricButton({
    required this.authenticating,
    required this.disabled,
    required this.onTap,
  });

  /// True while the biometric prompt/Firebase call is in progress — swaps
  /// the label to "Signing in…" and shows a small spinner.
  final bool authenticating;

  /// True whenever either auth flow is running (biometric OR email/password),
  /// so we lock this button against double-tap even if it isn't the initiator.
  final bool disabled;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        onTap: disabled ? null : onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primaryColor, primaryDark],
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (authenticating)
                const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              else
                const Icon(
                  Icons.fingerprint_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              const SizedBox(width: 12),
              Text(
                authenticating ? 'Signing in…' : 'Sign in with biometrics',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: dividerColor)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'or',
            style: const TextStyle(
              color: textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
            ),
          ),
        ),
        const Expanded(child: Divider(color: dividerColor)),
      ],
    );
  }
}
