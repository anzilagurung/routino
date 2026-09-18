import 'package:dartz/dartz.dart' hide Task;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_exception.dart';
import '../../../notification/shared/providers.dart';
import '../../../notification_log/shared/providers.dart';
import '../../domain/entity/task.dart';
import '../../domain/entity/task_params.dart';
import '../../shared/providers.dart';

/// Side-effect coordinator for task mutations.
///
/// Every mutation is followed by a notification (re)schedule — but a failure
/// to schedule does NOT roll the task change back (per PRD §24). Instead we
/// surface the error separately.
class TaskActions {
  const TaskActions(this._ref);

  final Ref _ref;

  Future<Either<AppException, Task>> create(CreateTaskParams params) async {
    final repo = _ref.read(taskRepositoryProvider);
    if (repo == null) return const Left(AppException.notAuthenticated());

    final result = await repo.createTask(params);
    await result.fold(
      (_) async {},
      (task) async {
        await _ref
            .read(notificationRepositoryProvider)
            .scheduleForTask(task);
        // Log every scheduled notification so the in-app Notifications
        // screen has a corresponding row for each.
        final logRepo = _ref.read(notificationLogRepositoryProvider);
        if (logRepo != null) {
          await logRepo.logScheduledForTask(task);
        }
      },
    );
    return result;
  }

  Future<Either<AppException, Task>> update(UpdateTaskParams params) async {
    final repo = _ref.read(taskRepositoryProvider);
    if (repo == null) return const Left(AppException.notAuthenticated());

    final result = await repo.updateTask(params);
    await result.fold(
      (_) async {},
      (task) async {
        await _ref
            .read(notificationRepositoryProvider)
            .rescheduleForTask(task);
        // Refresh log entries: drop stale rows tied to the old schedule and
        // re-write the new window.
        final logRepo = _ref.read(notificationLogRepositoryProvider);
        if (logRepo != null) {
          await logRepo.deleteEntriesForTask(task.id);
          await logRepo.logScheduledForTask(task);
        }
      },
    );
    return result;
  }

  Future<Either<AppException, Unit>> delete(String id) async {
    final repo = _ref.read(taskRepositoryProvider);
    if (repo == null) return const Left(AppException.notAuthenticated());

    // Cancel notifications first (idempotent — safe if the task fails to
    // delete afterwards). Also purge any log entries tied to this task.
    await _ref.read(notificationRepositoryProvider).cancelForTask(id);
    final logRepo = _ref.read(notificationLogRepositoryProvider);
    if (logRepo != null) {
      await logRepo.deleteEntriesForTask(id);
    }
    return repo.deleteTask(id);
  }

  Future<Either<AppException, Unit>> toggleCompletion({
    required String taskId,
    required DateTime scheduledAt,
    required bool completed,
  }) async {
    final repo = _ref.read(taskRepositoryProvider);
    if (repo == null) return const Left(AppException.notAuthenticated());

    if (completed) {
      // Best-effort cancel of any pending pre-reminder or 1-hour follow-up
      // for this specific occurrence. If cancellation fails we still record
      // the completion — a stale notification is a minor annoyance, a lost
      // completion tick is not.
      await _ref.read(notificationRepositoryProvider).cancelForOccurrence(
            taskId: taskId,
            scheduledAt: scheduledAt,
          );
      return repo.markOccurrenceCompleted(
        taskId: taskId,
        scheduledAt: scheduledAt,
      );
    }
    return repo.markOccurrenceIncomplete(
      taskId: taskId,
      scheduledAt: scheduledAt,
    );
  }
}

final taskActionsProvider = Provider<TaskActions>(TaskActions.new);
