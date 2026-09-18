import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/routes/app_routes.dart';
import '../../shared/providers.dart';

/// Splash — brand logo over the warm cream backdrop.
class SplashView extends ConsumerWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authUserStreamProvider, (_, next) {
      next.whenData((user) {
        if (!context.mounted) return;
        final route = user == null ? AppRoutes.login : AppRoutes.home;
        Navigator.of(context).pushNamedAndRemoveUntil(route, (_) => false);
      });
    });

    return Scaffold(
      backgroundColor: scaffoldBackground,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/logo.png',
              width: 128,
              height: 128,
              // If the asset can't be resolved (stale bundle, missing entry,
              // decode failure) surface a visible placeholder instead of
              // silently rendering an invisible 128x128 box.
              errorBuilder: (context, error, stack) {
                debugPrint('[SplashView] logo.png failed to load: $error');
                return Container(
                  width: 128,
                  height: 128,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: errorColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: errorColor),
                  ),
                  child: const Icon(
                    Icons.broken_image_outlined,
                    color: errorColor,
                    size: 32,
                  ),
                );
              },
            ),
            const SizedBox(height: 32),
            Text(
              AppConfig.appName,
              style: Theme.of(context)
                  .textTheme
                  .headlineLarge
                  ?.copyWith(color: textPrimary, letterSpacing: -0.8),
            ),
            const SizedBox(height: 8),
            Text(
              AppConfig.appTagline,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: textSecondary,
                    fontSize: 15,
                  ),
            ),
            const SizedBox(height: 40),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
