import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/routes/app_routes.dart';
import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/presentation/widgets/app_snackbar.dart';
import '../../../../core/presentation/widgets/section_header.dart';
import '../../../auth/biometric/shared/providers.dart';
import '../../../auth/presentation/notifier/auth_form_notifier.dart';
import '../../../auth/shared/providers.dart';
import '../../../notification/shared/providers.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserStreamProvider).value;

    return Scaffold(
      backgroundColor: scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // ---- Account card -------------------------------------------
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              boxShadow: shadowSm,
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [primaryColor, primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    (user?.email?.substring(0, 1).toUpperCase() ?? 'R'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.email ?? 'Signed in',
                        style: const TextStyle(
                          color: textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Personal account',
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          const SectionHeader(label: 'Content'),
          const SizedBox(height: 10),
          _SettingsBlock(
            children: [
              _SettingsTile(
                icon: Icons.folder_outlined,
                iconColor: accentColor,
                title: 'Categories',
                subtitle: 'Create, edit and remove task categories.',
                onTap: () => Navigator.of(context)
                    .pushNamed(AppRoutes.categories),
              ),
            ],
          ),
          const SizedBox(height: 24),

          const SectionHeader(label: 'Reminders'),
          const SizedBox(height: 10),
          _SettingsBlock(
            children: [
              _SettingsTile(
                icon: Icons.notifications_active_outlined,
                iconColor: primaryColor,
                title: 'Notification permission',
                subtitle: 'Enable if reminders are not appearing.',
                onTap: () async {
                  final granted = await ref
                      .read(notificationRepositoryProvider)
                      .requestPermission();
                  if (!context.mounted) return;
                  AppSnackbar.showInfo(
                    context,
                    granted ? 'Permission granted' : 'Permission denied',
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 24),

          const SectionHeader(label: 'Security'),
          const SizedBox(height: 10),
          _BiometricSection(),
          const SizedBox(height: 24),

          const SectionHeader(label: 'About'),
          const SizedBox(height: 10),
          _SettingsBlock(
            children: [
              _SettingsTile(
                icon: Icons.info_outline,
                iconColor: infoColor,
                title: AppConfig.appName,
                subtitle: AppConfig.appTagline,
                onTap: null,
              ),
            ],
          ),
          const SizedBox(height: 24),

          const SectionHeader(label: 'Account'),
          const SizedBox(height: 10),
          _SettingsBlock(
            children: [
              _SettingsTile(
                icon: Icons.logout_rounded,
                iconColor: errorColor,
                title: 'Sign out',
                subtitle: 'Your data stays in the cloud.',
                titleColor: errorColor,
                onTap: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Sign out?'),
                      content: const Text(
                        'You can sign back in with your email or biometrics '
                        'at any time.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: errorColor,
                          ),
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Sign out'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true) return;
                  if (!context.mounted) return;

                  await ref
                      .read(notificationRepositoryProvider)
                      .cancelAll();
                  // Biometric credentials are intentionally preserved —
                  // biometric IS the quick-unlock, so wiping it on every
                  // sign-out would defeat the purpose. To fully remove
                  // biometric access, toggle Security → Sign in with
                  // biometrics OFF.
                  final result =
                      await ref.read(authRepositoryProvider).signOut();
                  if (!context.mounted) return;
                  result.fold(
                    (err) =>
                        AppSnackbar.showError(context, err.displayMessage),
                    (_) {
                      // Reset the presentation-layer form state so a stale
                      // `signedIn: true` from the prior session doesn't
                      // suppress the LoginView listener's navigation guard
                      // on the next successful sign-in (email or biometric).
                      ref.read(authFormNotifierProvider.notifier).reset();
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        AppRoutes.login,
                        (_) => false,
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Biometric login toggle row. Only shown when the device actually supports
/// biometrics — no point offering it on a device without hardware. When the
/// user turns it OFF we clear stored credentials; when they turn it ON we
/// require them to be currently signed in AND to have the last session's
/// email/password stashed in `AuthFormNotifier` (i.e., they just logged in).
class _BiometricSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final available = ref.watch(biometricAvailableProvider).value ?? false;
    final enabled = ref.watch(biometricEnabledProvider).value ?? false;

    if (!available) {
      return _SettingsBlock(
        children: [
          _SettingsTile(
            icon: Icons.fingerprint_rounded,
            iconColor: textMuted,
            title: 'Biometric sign-in unavailable',
            subtitle:
                'This device has no enrolled fingerprint or face unlock.',
            onTap: null,
          ),
        ],
      );
    }

    return _SettingsBlock(
      children: [
        _SettingsToggleTile(
          icon: Icons.fingerprint_rounded,
          iconColor: primaryColor,
          title: 'Sign in with biometrics',
          subtitle: enabled
              ? 'Enabled. Use fingerprint or face unlock next time.'
              : 'Skip typing your password on this device.',
          value: enabled,
          onChanged: (v) async {
            final notifier = ref.read(authFormNotifierProvider.notifier);
            if (v) {
              final ok = await notifier.enableBiometricWithLastCredentials();
              if (!context.mounted) return;
              if (ok) {
                AppSnackbar.showSuccess(
                  context,
                  'Biometric sign-in enabled',
                );
              } else {
                AppSnackbar.showInfo(
                  context,
                  'Sign in with email once, then enable this.',
                );
              }
            } else {
              await notifier.disableBiometric();
              if (!context.mounted) return;
              AppSnackbar.showInfo(context, 'Biometric sign-in disabled');
            }
          },
        ),
      ],
    );
  }
}

class _SettingsToggleTile extends StatelessWidget {
  const _SettingsToggleTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: textSecondary,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeThumbColor: primaryColor,
          ),
        ],
      ),
    );
  }
}

class _SettingsBlock extends StatelessWidget {
  const _SettingsBlock({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        boxShadow: shadowSm,
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.titleColor,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: titleColor ?? textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: textSecondary,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                const Icon(
                  Icons.chevron_right_rounded,
                  color: textMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
