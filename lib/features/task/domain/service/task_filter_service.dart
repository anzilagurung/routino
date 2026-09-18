import '../entity/completion_status.dart';
import '../entity/task.dart';
import '../entity/task_completion.dart';
import '../entity/task_filter.dart';

/// Applies a [TaskFilter] to a list of tasks.
///
/// The date/range filter matches the task's ANCHOR date — i.e. the "date
/// you set when creating the task", the same value shown in Task Details.
/// Recurring tasks are not expanded into generated occurrences here; that
/// would make the filter mean "any day this task ever fires", which read
/// as noise to users who think of each task as having one canonical date.
///
/// Completion filtering requires the caller to pass the current completions
/// list; without it, [CompletionStatus.completed] and [pending] act as
/// "match nothing / everything" respectively.
class TaskFilterService {
  const TaskFilterService();

  List<Task> apply(
    List<Task> tasks,
    TaskFilter filter, {
    List<TaskCompletion> completions = const [],
  }) {
    if (filter.isEmpty) return tasks;

    return tasks.where((task) {
      if (filter.frequency != null &&
          task.recurrence.frequency != filter.frequency) {
        return false;
      }
      if (filter.categoryId != null && task.categoryId != filter.categoryId) {
        return false;
      }
      if (filter.range != null) {
        // showDateRangePicker returns both endpoints at midnight of the
        // picked days — semantically "start-day through end-day inclusive".
        // Convert to a half-open [start, exclusiveEnd) window so we can use
        // a strict `<` comparison and match a same-day range cleanly.
        final rangeStart = _dateOnly(filter.range!.start);
        final exclusiveEnd =
            _dateOnly(filter.range!.end).add(const Duration(days: 1));
        final anchor = task.anchorDateTime;
        if (anchor.isBefore(rangeStart) || !anchor.isBefore(exclusiveEnd)) {
          return false;
        }
      }
      if (filter.completionStatus != CompletionStatus.all) {
        final done = _isTaskCompleted(task, completions);
        if (filter.completionStatus == CompletionStatus.completed && !done) {
          return false;
        }
        if (filter.completionStatus == CompletionStatus.pending && done) {
          return false;
        }
      }
      return true;
    }).toList(growable: false);
  }

  /// "Is the task's anchor occurrence completed?" — used by the completion
  /// filter on the All Tasks screen. Same key scheme the notification
  /// scheduler and toggle handlers use.
  bool _isTaskCompleted(Task task, List<TaskCompletion> completions) {
    final anchorId = _occurrenceKey(task.id, task.anchorDateTime);
    return completions.any((c) => c.id == anchorId);
  }

  String _occurrenceKey(String taskId, DateTime dt) {
    String pad(int v, [int w = 2]) => v.toString().padLeft(w, '0');
    return '$taskId#${pad(dt.year, 4)}${pad(dt.month)}${pad(dt.day)}'
        '${pad(dt.hour)}${pad(dt.minute)}';
  }

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);
}
