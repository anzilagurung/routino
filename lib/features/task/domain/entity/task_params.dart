import 'package:freezed_annotation/freezed_annotation.dart';

import 'recurrence.dart';
import 'time_of_day_value.dart';

part 'task_params.freezed.dart';

/// Input params for creating a new task. The id / timestamps are assigned by
/// the repository so the UI never invents them.
@freezed
abstract class CreateTaskParams with _$CreateTaskParams {
  const factory CreateTaskParams({
    required String title,
    required String description,
    required String categoryId,
    required DateTime anchorDate,
    required TimeOfDayValue time,
    required Recurrence recurrence,
  }) = _CreateTaskParams;
}

/// Input params for updating an existing task. The id is required; everything
/// else is a full replacement of the previous value.
@freezed
abstract class UpdateTaskParams with _$UpdateTaskParams {
  const factory UpdateTaskParams({
    required String id,
    required String title,
    required String description,
    required String categoryId,
    required DateTime anchorDate,
    required TimeOfDayValue time,
    required Recurrence recurrence,
    @Default(true) bool active,
  }) = _UpdateTaskParams;
}
