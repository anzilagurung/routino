import 'package:dartz/dartz.dart' hide Task;

import '../../../../core/error/app_exception.dart';
import '../../../task/domain/entity/task.dart';
import '../entity/notification_log_entry.dart';
import '../entity/notification_source.dart';

/// Stores and retrieves the user's in-app notifications history.
abstract class NotificationLogRepository {
  Stream<List<NotificationLogEntry>> watchEntries();

  /// Writes both a pre-reminder entry AND a late-follow-up entry for every
  /// generated occurrence of [task]. Called after successful scheduling so
  /// each fired notification has a corresponding log row.
  Future<Either<AppException, Unit>> logScheduledForTask(Task task);

  /// Removes any log entries associated with a specific task — used when
  /// the task is deleted or its schedule changes and old entries no longer
  /// reflect what will actually fire.
  Future<Either<AppException, Unit>> deleteEntriesForTask(String taskId);

  /// Writes a single ad-hoc entry — used for FCM pushes and other one-off
  /// notifications that don't come from a task's scheduled window.
  Future<Either<AppException, Unit>> logOneOff({
    required String title,
    required String body,
    required NotificationSource source,
    DateTime? occurredAt,
    String? taskId,
  });

  Future<Either<AppException, Unit>> deleteEntry(String id);

  Future<Either<AppException, Unit>> clearAll();
}
