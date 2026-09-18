import '../entity/recurrence.dart';
import '../entity/task.dart';
import '../entity/task_occurrence.dart';
import '../entity/time_of_day_value.dart';

/// Pure functions that turn a [Task] into concrete [TaskOccurrence]s.
///
/// No IO, no Firebase, no notifications — this is the calendar math that both
/// the UI (to show upcoming instances) and the notification scheduler share.
class RecurrenceCalculator {
  const RecurrenceCalculator();

  /// Returns the next [count] scheduled datetimes for [task], starting from
  /// [from] (defaults to now). Result is sorted ascending.
  ///
  /// For `Frequency.once`, returns at most one occurrence — the anchor
  /// datetime if it is at or after [from].
  ///
  /// For monthly recurrences, days that don't exist in a given month (e.g.
  /// 31 in February) are simply skipped — the PRD's "sensible behavior"
  /// requirement.
  List<DateTime> nextOccurrences(
    Task task, {
    DateTime? from,
    int count = 30,
  }) {
    final anchor = task.anchorDateTime;
    final start = from ?? DateTime.now();

    return task.recurrence.when(
      once: () => _onceOccurrences(anchor, start),
      daily: () => _dailyOccurrences(anchor, start, task.time, count),
      weekly: (weekdays) =>
          _weeklyOccurrences(anchor, start, task.time, weekdays, count),
      monthly: (daysOfMonth) =>
          _monthlyOccurrences(anchor, start, task.time, daysOfMonth, count),
    );
  }

  /// Build [TaskOccurrence]s (task + scheduledAt pairs) for a task.
  List<TaskOccurrence> nextOccurrenceEntities(
    Task task, {
    DateTime? from,
    int count = 30,
  }) {
    return nextOccurrences(task, from: from, count: count)
        .map((dt) => TaskOccurrence(task: task, scheduledAt: dt))
        .toList(growable: false);
  }

  /// Every occurrence of [task] from its anchor up to and including [until]
  /// (defaults to end-of-today, local). Returns empty when the anchor
  /// itself is past [until].
  ///
  /// Unlike [nextOccurrences] this is range-bounded rather than count-
  /// bounded — the caller doesn't have to guess how many firings could
  /// fall in the window. Used by the All Tasks screen to render one card
  /// per historical occurrence of a recurring task.
  List<DateTime> occurrencesUpTo(Task task, {DateTime? until}) {
    final anchor = task.anchorDateTime;
    final endInclusive = until ?? _endOfToday();
    if (anchor.isAfter(endInclusive)) return const [];

    return task.recurrence.when(
      once: () => [anchor],
      daily: () => _dailyUpTo(anchor, task.time, endInclusive),
      weekly: (weekdays) =>
          _weeklyUpTo(anchor, task.time, weekdays, endInclusive),
      monthly: (daysOfMonth) =>
          _monthlyUpTo(anchor, task.time, daysOfMonth, endInclusive),
    );
  }

  // ---- private helpers -------------------------------------------------

  List<DateTime> _onceOccurrences(DateTime anchor, DateTime from) {
    if (anchor.isBefore(from)) return const [];
    return [anchor];
  }

  List<DateTime> _dailyOccurrences(
    DateTime anchor,
    DateTime from,
    TimeOfDayValue time,
    int count,
  ) {
    final results = <DateTime>[];
    // Start from either the anchor day, or today — whichever is later.
    var day = _dateOnly(anchor).isAfter(_dateOnly(from))
        ? _dateOnly(anchor)
        : _dateOnly(from);

    while (results.length < count) {
      final candidate = time.applyTo(day);
      if (!candidate.isBefore(from)) results.add(candidate);
      day = day.add(const Duration(days: 1));
    }
    return results;
  }

  List<DateTime> _weeklyOccurrences(
    DateTime anchor,
    DateTime from,
    TimeOfDayValue time,
    Set<int> weekdays,
    int count,
  ) {
    if (weekdays.isEmpty) return const [];

    final results = <DateTime>[];
    var day = _dateOnly(anchor).isAfter(_dateOnly(from))
        ? _dateOnly(anchor)
        : _dateOnly(from);

    // Cap the scan so a nonsensical input can't loop forever. Enough to fill
    // any reasonable [count].
    final maxScan = count * 8 + 60;
    var scanned = 0;
    while (results.length < count && scanned < maxScan) {
      if (weekdays.contains(day.weekday)) {
        final candidate = time.applyTo(day);
        if (!candidate.isBefore(from)) results.add(candidate);
      }
      day = day.add(const Duration(days: 1));
      scanned++;
    }
    return results;
  }

  List<DateTime> _monthlyOccurrences(
    DateTime anchor,
    DateTime from,
    TimeOfDayValue time,
    Set<int> daysOfMonth,
    int count,
  ) {
    if (daysOfMonth.isEmpty) return const [];

    final results = <DateTime>[];
    // Start at the earlier of anchor's month or from's month.
    var cursor = DateTime(
      anchor.year > from.year ||
              (anchor.year == from.year && anchor.month > from.month)
          ? anchor.year
          : from.year,
      anchor.year > from.year ||
              (anchor.year == from.year && anchor.month > from.month)
          ? anchor.month
          : from.month,
    );

    // Reasonable safety bound: ~24 years of months.
    final maxMonths = count * 12 + 288;
    var scanned = 0;
    while (results.length < count && scanned < maxMonths) {
      final lastDay = _lastDayOfMonth(cursor.year, cursor.month);
      final sortedDays = daysOfMonth.toList()..sort();
      for (final d in sortedDays) {
        if (d > lastDay) continue; // e.g. 31 in Feb — skip per PRD.
        final candidate = time.applyTo(DateTime(cursor.year, cursor.month, d));
        if (!candidate.isBefore(from)) {
          results.add(candidate);
          if (results.length >= count) break;
        }
      }
      cursor = DateTime(cursor.year, cursor.month + 1);
      scanned++;
    }
    return results;
  }

  // ---- range-bounded (occurrencesUpTo) --------------------------------

  DateTime _endOfToday() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
  }

  List<DateTime> _dailyUpTo(
    DateTime anchor,
    TimeOfDayValue time,
    DateTime endInclusive,
  ) {
    final results = <DateTime>[];
    var day = _dateOnly(anchor);
    while (true) {
      final candidate = time.applyTo(day);
      if (candidate.isAfter(endInclusive)) break;
      if (!candidate.isBefore(anchor)) results.add(candidate);
      day = day.add(const Duration(days: 1));
    }
    return results;
  }

  List<DateTime> _weeklyUpTo(
    DateTime anchor,
    TimeOfDayValue time,
    Set<int> weekdays,
    DateTime endInclusive,
  ) {
    if (weekdays.isEmpty) return const [];
    final results = <DateTime>[];
    var day = _dateOnly(anchor);
    while (true) {
      final candidate = time.applyTo(day);
      if (candidate.isAfter(endInclusive)) break;
      if (weekdays.contains(day.weekday) && !candidate.isBefore(anchor)) {
        results.add(candidate);
      }
      day = day.add(const Duration(days: 1));
    }
    return results;
  }

  List<DateTime> _monthlyUpTo(
    DateTime anchor,
    TimeOfDayValue time,
    Set<int> daysOfMonth,
    DateTime endInclusive,
  ) {
    if (daysOfMonth.isEmpty) return const [];
    final results = <DateTime>[];
    var cursor = DateTime(anchor.year, anchor.month);
    final sortedDays = daysOfMonth.toList()..sort();
    while (true) {
      // Bail as soon as day 1 of the cursor month is past the window —
      // every candidate day in this and later months will be too.
      final firstOfMonth =
          time.applyTo(DateTime(cursor.year, cursor.month, 1));
      if (firstOfMonth.isAfter(endInclusive)) break;

      final lastDay = _lastDayOfMonth(cursor.year, cursor.month);
      for (final d in sortedDays) {
        if (d > lastDay) continue; // e.g. 31 in Feb — skip per PRD.
        final candidate =
            time.applyTo(DateTime(cursor.year, cursor.month, d));
        if (candidate.isAfter(endInclusive)) break;
        if (!candidate.isBefore(anchor)) results.add(candidate);
      }
      cursor = DateTime(cursor.year, cursor.month + 1);
    }
    return results;
  }

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  int _lastDayOfMonth(int year, int month) {
    // Day 0 of the *next* month is the last day of the current month.
    return DateTime(year, month + 1, 0).day;
  }
}
