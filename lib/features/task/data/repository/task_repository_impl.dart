import 'package:dartz/dartz.dart' hide Task;

import '../../../../core/error/app_exception.dart';
import '../../../../core/utils/firestore_error_mapper.dart';
import '../../domain/entity/task.dart';
import '../../domain/entity/task_completion.dart';
import '../../domain/entity/task_occurrence.dart';
import '../../domain/entity/task_params.dart';
import '../../domain/repository/task_repository.dart';
import '../data_source/task_remote_data_source.dart';
import '../model/task_completion_model.dart';
import '../model/task_model.dart';

class TaskRepositoryImpl implements TaskRepository {
  const TaskRepositoryImpl(this._remote);

  final TaskRemoteDataSource _remote;

  @override
  Stream<List<Task>> watchTasks() => _remote.watchTasks().map(
        (models) => models.map((m) => m.toDomain()).toList(),
      );

  @override
  Future<Either<AppException, Task>> getTask(String id) async {
    try {
      final model = await _remote.getTask(id);
      return Right(model.toDomain());
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  @override
  Future<Either<AppException, Task>> createTask(
    CreateTaskParams params,
  ) async {
    try {
      final now = DateTime.now();
      final task = Task(
        id: '', // assigned in remote data source
        title: params.title.trim(),
        description: params.description.trim(),
        categoryId: params.categoryId,
        anchorDate: params.anchorDate,
        time: params.time,
        recurrence: params.recurrence,
        createdAt: now,
        updatedAt: now,
        active: true,
      );
      final model = TaskModel.fromDomain(task);
      final created = await _remote.createTask(model);
      return Right(created.toDomain());
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  @override
  Future<Either<AppException, Task>> updateTask(
    UpdateTaskParams params,
  ) async {
    try {
      // Preserve createdAt if we can — fetch existing first.
      final existing = await _remote.getTask(params.id);
      final task = Task(
        id: params.id,
        title: params.title.trim(),
        description: params.description.trim(),
        categoryId: params.categoryId,
        anchorDate: params.anchorDate,
        time: params.time,
        recurrence: params.recurrence,
        createdAt: existing.createdAt,
        updatedAt: DateTime.now(),
        active: params.active,
      );
      final model = TaskModel.fromDomain(task);
      await _remote.updateTask(model);
      return Right(task);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  @override
  Future<Either<AppException, Unit>> deleteTask(String id) async {
    try {
      await _remote.deleteTask(id);
      return const Right(unit);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  @override
  Stream<List<TaskCompletion>> watchCompletions() =>
      _remote.watchCompletions().map(
            (list) => list.map((m) => m.toDomain()).toList(),
          );

  @override
  Future<Either<AppException, Unit>> markOccurrenceCompleted({
    required String taskId,
    required DateTime scheduledAt,
  }) async {
    try {
      final occurrenceId = _occurrenceId(taskId, scheduledAt);
      await _remote.markOccurrenceCompleted(
        TaskCompletionModel(
          id: occurrenceId,
          taskId: taskId,
          scheduledAt: scheduledAt,
          completedAt: DateTime.now(),
        ),
      );
      return const Right(unit);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  @override
  Future<Either<AppException, Unit>> markOccurrenceIncomplete({
    required String taskId,
    required DateTime scheduledAt,
  }) async {
    try {
      final occurrenceId = _occurrenceId(taskId, scheduledAt);
      await _remote.markOccurrenceIncomplete(occurrenceId);
      return const Right(unit);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  /// Must match [TaskOccurrence.id] exactly. Duplicated here rather than
  /// constructing a Task just to reuse the getter.
  String _occurrenceId(String taskId, DateTime scheduledAt) {
    String pad(int value, [int width = 2]) =>
        value.toString().padLeft(width, '0');
    return '$taskId#${pad(scheduledAt.year, 4)}${pad(scheduledAt.month)}'
        '${pad(scheduledAt.day)}${pad(scheduledAt.hour)}'
        '${pad(scheduledAt.minute)}';
  }
}
