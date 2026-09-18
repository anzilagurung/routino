import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/notification/shared/providers.dart';
import '../../features/notification_log/shared/providers.dart';
import '../../features/task/shared/providers.dart';

/// Reschedules every task's rolling notification window when the tasks stream
/// first resolves, AND refreshes the in-app notifications-log entries to
/// point at each task's next-upcoming occurrence. This covers:
///   - App fresh start
///   - Device restart (via `initializeApp` on next launch)
///   - Timezone / date change
///   - Notification permission newly granted
///   - Yesterday's "upcoming" transitioning to "delivered" — need to add
///     the following occurrence's entry
///
/// It also runs whenever the task list changes — that's harmless (upserts
/// are idempotent by deterministic id) and avoids a separate signal.
///
/// Wire it up in `AppRoot` via `ref.watch(bootReschedulerProvider);`.
final bootReschedulerProvider = Provider<void>((ref) {
  ref.listen(tasksStreamProvider, (previous, next) {
    next.whenData((tasks) async {
      await ref
          .read(notificationRepositoryProvider)
          .rescheduleAll(tasks);

      // Refresh the notification-log's "upcoming" rows for each active
      // task. Delivered rows are preserved as history.
      final logRepo = ref.read(notificationLogRepositoryProvider);
      if (logRepo != null) {
        for (final task in tasks.where((t) => t.active)) {
          await logRepo.logScheduledForTask(task);
        }
      }
    });
  });
});
