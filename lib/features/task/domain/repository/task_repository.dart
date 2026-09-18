import 'package:dartz/dartz.dart' hide Task;

import '../../../../core/error/app_exception.dart';
import '../entity/task.dart';
import '../entity/task_completion.dart';
import '../entity/task_params.dart';

/// Contract for the task feature's data layer. Implemented in `data/repository`.
abstract class TaskRepository {
  Stream<List<Task>> watchTasks();

  Future<Either<AppException, Task>> getTask(String id);

  Future<Either<AppException, Task>> createTask(CreateTaskParams params);

  Future<Either<AppException, Task>> updateTask(UpdateTaskParams params);

  Future<Either<AppException, Unit>> deleteTask(String id);

  /// Completion state is stored in a separate subcollection so it doesn't
  /// bloat the task doc and so recurring tasks can have per-occurrence marks.
  Stream<List<TaskCompletion>> watchCompletions();

  Future<Either<AppException, Unit>> markOccurrenceCompleted({
    required String taskId,
    required DateTime scheduledAt,
  });

  Future<Either<AppException, Unit>> markOccurrenceIncomplete({
    required String taskId,
    required DateTime scheduledAt,
  });
}
