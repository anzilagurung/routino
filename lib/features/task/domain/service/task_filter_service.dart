import '../entity/completion_status.dart';
import '../entity/task_filter.dart';
import '../entity/task_occurrence.dart';

/// Applies a [TaskFilter] to a list of [TaskOccurrence]s.
///
/// The date/range filter matches the occurrence's `scheduledAt` — so
/// filtering "Sep 18" surfaces every recurring firing that lands on
/// Sep 18, not only tasks whose anchor is Sep 18. Combined with the
/// occurrence-expansion providers, this makes the All Tasks screen
/// consistent with the way Home resolves recurring tasks.
///
/// Completion filtering reads `occurrence.completed` directly; the caller
/// is responsible for joining occurrences with completion records before
/// passing them in.
class TaskFilterService {
  const TaskFilterService();

  List<TaskOccurrence> applyToOccurrences(
    List<TaskOccurrence> occurrences,
    TaskFilter filter,
  ) {
    if (filter.isEmpty) return occurrences;

    return occurrences.where((occ) {
      final task = occ.task;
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
        if (occ.scheduledAt.isBefore(rangeStart) ||
            !occ.scheduledAt.isBefore(exclusiveEnd)) {
          return false;
        }
      }
      if (filter.completionStatus != CompletionStatus.all) {
        if (filter.completionStatus == CompletionStatus.completed &&
            !occ.completed) {
          return false;
        }
        if (filter.completionStatus == CompletionStatus.pending &&
            occ.completed) {
          return false;
        }
      }
      return true;
    }).toList(growable: false);
  }

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);
}
