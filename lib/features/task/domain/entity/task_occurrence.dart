import 'package:freezed_annotation/freezed_annotation.dart';

import 'task.dart';

part 'task_occurrence.freezed.dart';

/// A single scheduled instance of a task — generated from a [Task] +
/// [Recurrence].
///
/// Occurrences are ephemeral in Firestore for the *upcoming* window (we
/// generate them on the fly), but *completion state* is persisted per
/// occurrence — see `TaskCompletion`.
@freezed
abstract class TaskOccurrence with _$TaskOccurrence {
  const factory TaskOccurrence({
    required Task task,
    required DateTime scheduledAt,
    @Default(false) bool completed,
  }) = _TaskOccurrence;

  const TaskOccurrence._();

  /// Deterministic identifier for this occurrence — used both as the
  /// Firestore completion doc ID and as the local notification ID hash
  /// input. Format: `{taskId}#{yyyymmddhhmm}`.
  String get id =>
      '${task.id}#${_pad(scheduledAt.year, 4)}${_pad(scheduledAt.month)}'
      '${_pad(scheduledAt.day)}${_pad(scheduledAt.hour)}'
      '${_pad(scheduledAt.minute)}';

  static String _pad(int value, [int width = 2]) =>
      value.toString().padLeft(width, '0');
}
