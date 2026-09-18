import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/notification_repository_impl.dart';
import '../domain/repository/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepositoryImpl(),
);

/// One-shot bootstrap that requests OS notification permission (Android 13+
/// POST_NOTIFICATIONS, Android 12+ SCHEDULE_EXACT_ALARM, iOS alert/badge/sound)
/// on first read. Idempotent — the OS ignores repeat prompts once granted.
///
/// Wire this into `HomeView` via `ref.watch(notificationPermissionBootstrapProvider);`
/// so the prompt appears the first time a signed-in user reaches Home. Without
/// this, reminders silently fail to fire because the OS discards them.
final notificationPermissionBootstrapProvider =
    FutureProvider<bool>((ref) async {
  final repo = ref.watch(notificationRepositoryProvider);
  if (await repo.hasPermission()) return true;
  return repo.requestPermission();
});
