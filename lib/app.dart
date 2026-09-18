import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/presentation/routes/app_router.dart';
import 'core/presentation/routes/app_routes.dart';
import 'core/presentation/theme/app_theme.dart';
import 'core/shared/boot_rescheduler.dart';
import 'features/notification_log/shared/fcm_listener.dart';

/// Root widget. Attaches the router, applies the theme, and hooks up the
/// boot-time notification rescheduler.
class RoutinoApp extends ConsumerWidget {
  const RoutinoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Subscribing here keeps the rescheduler alive for the whole app
    // lifecycle. It emits a re-schedule any time the task list changes.
    ref.watch(bootReschedulerProvider);
    // Subscribe to foreground FCM messages so they land in the in-app
    // notifications list.
    ref.watch(fcmListenerProvider);

    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      initialRoute: AppRoutes.splash,
      onGenerateRoute: onGenerateRoute,
    );
  }
}
