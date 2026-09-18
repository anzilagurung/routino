import 'package:dartz/dartz.dart' hide Task;

import '../../../../core/error/app_exception.dart';
import '../../../task/domain/entity/task.dart';

/// Abstracts the notification layer away from the rest of the app so nothing
/// above depends on `flutter_local_notifications`.
///
/// A single [Task] can produce many scheduled notifications (rolling window
/// for recurring tasks). All notifications for a task are keyed by a
/// deterministic id derived from the task + occurrence, so
/// [cancelForTask] / [rescheduleForTask] can find them all.
abstract class NotificationRepository {
  Future<void> initialize();

  Future<bool> requestPermission();

  Future<bool> hasPermission();

  Future<Either<AppException, Unit>> scheduleForTask(Task task);

  Future<Either<AppException, Unit>> rescheduleForTask(Task task);

  Future<Either<AppException, Unit>> cancelForTask(String taskId);

  /// Cancels both the pre-reminder and the 1-hour follow-up for a single
  /// occurrence — used when the user marks that occurrence complete before
  /// either notification has fired.
  Future<Either<AppException, Unit>> cancelForOccurrence({
    required String taskId,
    required DateTime scheduledAt,
  });

  /// Cancels every pending notification we own — used when the user signs out.
  Future<Either<AppException, Unit>> cancelAll();

  /// Reschedules every task's rolling window — used at app start and after
  /// device restart / timezone change.
  Future<Either<AppException, Unit>> rescheduleAll(List<Task> tasks);
}
