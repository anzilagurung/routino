import 'package:freezed_annotation/freezed_annotation.dart';

part 'task_completion.freezed.dart';

/// Persisted completion state for a specific occurrence.
///
/// Uses the [TaskOccurrence.id] format as its own [id] so completing an
/// occurrence is a simple `set()` with a deterministic key — no queries.
@freezed
abstract class TaskCompletion with _$TaskCompletion {
  const factory TaskCompletion({
    required String id,
    required String taskId,
    required DateTime scheduledAt,
    required DateTime completedAt,
  }) = _TaskCompletion;
}
