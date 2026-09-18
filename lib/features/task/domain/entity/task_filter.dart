import 'package:freezed_annotation/freezed_annotation.dart';

import 'completion_status.dart';
import 'frequency.dart';

part 'task_filter.freezed.dart';

/// Combined filter for the task list screens.
///
/// `null` on any axis means "no filter". Filters are AND-ed together.
/// A single day is filtered as a range with the same start and end — no
/// separate single-date axis. [completionStatus] defaults to `all` and only
/// applies when the consumer passes the completions list to the filter
/// service.
@freezed
abstract class TaskFilter with _$TaskFilter {
  const factory TaskFilter({
    Frequency? frequency,
    String? categoryId,
    DateTimeRange? range,
    @Default(CompletionStatus.all) CompletionStatus completionStatus,
  }) = _TaskFilter;

  const TaskFilter._();

  static const empty = TaskFilter();

  bool get isEmpty =>
      frequency == null &&
      categoryId == null &&
      range == null &&
      completionStatus == CompletionStatus.all;
}

/// Small value object because we don't want a Flutter `DateTimeRange` leaking
/// into the domain layer.
class DateTimeRange {
  const DateTimeRange({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  @override
  bool operator ==(Object other) =>
      other is DateTimeRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}
