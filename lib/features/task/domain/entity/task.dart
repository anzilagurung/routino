import 'package:freezed_annotation/freezed_annotation.dart';

import 'recurrence.dart';
import 'time_of_day_value.dart';

part 'task.freezed.dart';

/// Canonical task entity — the domain layer never sees Firestore types.
///
/// `anchorDate` + `time` together form the *reference* moment for a task. For
/// `once`, that IS the task datetime. For recurring tasks, `anchorDate` is
/// simply the first date at/after which the recurrence starts.
@freezed
abstract class Task with _$Task {
  const factory Task({
    required String id,
    required String title,
    required String description,
    required String categoryId,
    required DateTime anchorDate,
    required TimeOfDayValue time,
    required Recurrence recurrence,
    required DateTime createdAt,
    required DateTime updatedAt,
    @Default(true) bool active,
  }) = _Task;

  const Task._();

  /// Convenience: the first scheduled moment for this task (anchor + time).
  DateTime get anchorDateTime => time.applyTo(anchorDate);
}
