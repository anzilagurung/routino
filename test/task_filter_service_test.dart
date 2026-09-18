import 'package:flutter_test/flutter_test.dart';
import 'package:routino/features/task/domain/entity/completion_status.dart';
import 'package:routino/features/task/domain/entity/frequency.dart';
import 'package:routino/features/task/domain/entity/recurrence.dart';
import 'package:routino/features/task/domain/entity/task.dart';
import 'package:routino/features/task/domain/entity/task_filter.dart';
import 'package:routino/features/task/domain/entity/task_occurrence.dart';
import 'package:routino/features/task/domain/entity/time_of_day_value.dart';
import 'package:routino/features/task/domain/service/task_filter_service.dart';

void main() {
  const service = TaskFilterService();

  Task make({
    required String id,
    required Frequency frequency,
    required String categoryId,
    required DateTime anchor,
  }) {
    return Task(
      id: id,
      title: id,
      description: '',
      categoryId: categoryId,
      anchorDate: anchor,
      time: const TimeOfDayValue(hour: 8, minute: 0),
      recurrence: switch (frequency) {
        Frequency.once => const Recurrence.once(),
        Frequency.daily => const Recurrence.daily(),
        Frequency.weekly => const Recurrence.weekly(weekdays: {1}),
        Frequency.monthly => const Recurrence.monthly(daysOfMonth: {1}),
      },
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );
  }

  TaskOccurrence occ(
    Task task,
    DateTime scheduledAt, {
    bool completed = false,
  }) =>
      TaskOccurrence(task: task, scheduledAt: scheduledAt, completed: completed);

  final taskA = make(
    id: 'a',
    frequency: Frequency.daily,
    categoryId: 'health',
    anchor: DateTime(2026, 9, 16),
  );
  final taskB = make(
    id: 'b',
    frequency: Frequency.weekly,
    categoryId: 'personal',
    anchor: DateTime(2026, 9, 20),
  );
  final taskC = make(
    id: 'c',
    frequency: Frequency.monthly,
    categoryId: 'finance',
    anchor: DateTime(2026, 10, 5),
  );
  final taskD = make(
    id: 'd',
    frequency: Frequency.once,
    categoryId: 'personal',
    anchor: DateTime(2026, 12, 1),
  );

  // A mix meant to exercise every axis: two firings of the daily task
  // (one completed, one pending), one weekly firing, one monthly firing,
  // and the once task.
  final occurrences = [
    occ(taskA, DateTime(2026, 9, 16, 8), completed: true),
    occ(taskA, DateTime(2026, 9, 17, 8)),
    occ(taskB, DateTime(2026, 9, 20, 8)),
    occ(taskC, DateTime(2026, 10, 5, 8)),
    occ(taskD, DateTime(2026, 12, 1, 8)),
  ];

  test('no filter → returns everything', () {
    expect(
      service.applyToOccurrences(occurrences, TaskFilter.empty).length,
      5,
    );
  });

  test('frequency filter narrows to the matching frequency', () {
    final r = service.applyToOccurrences(
      occurrences,
      const TaskFilter(frequency: Frequency.weekly),
    );
    expect(r.map((o) => o.task.id), ['b']);
  });

  test('category filter narrows across all occurrences of that category', () {
    final r = service.applyToOccurrences(
      occurrences,
      const TaskFilter(categoryId: 'personal'),
    );
    expect(r.map((o) => o.task.id), ['b', 'd']);
  });

  test('date filter matches OCCURRENCE dates, expanding recurring tasks', () {
    // Filtering Sep 17 must match the daily task's Sep 17 firing even
    // though its anchor is Sep 16 — the whole point of the rewrite.
    final r = service.applyToOccurrences(
      occurrences,
      TaskFilter(
        range: DateTimeRange(
          start: DateTime(2026, 9, 17),
          end: DateTime(2026, 9, 17),
        ),
      ),
    );
    expect(r.map((o) => o.task.id), ['a']);
    expect(r.single.scheduledAt, DateTime(2026, 9, 17, 8));
  });

  test('date range spanning multiple days returns every firing inside it', () {
    final r = service.applyToOccurrences(
      occurrences,
      TaskFilter(
        range: DateTimeRange(
          start: DateTime(2026, 9, 16),
          end: DateTime(2026, 9, 20),
        ),
      ),
    );
    // a (Sep 16, Sep 17) + b (Sep 20).
    expect(r.map((o) => o.task.id), ['a', 'a', 'b']);
  });

  test('range end day is inclusive (same-day range)', () {
    final r = service.applyToOccurrences(
      occurrences,
      TaskFilter(
        range: DateTimeRange(
          start: DateTime(2026, 9, 20),
          end: DateTime(2026, 9, 20),
        ),
      ),
    );
    expect(r.map((o) => o.task.id), ['b']);
  });

  test('range that matches no occurrence returns empty', () {
    final r = service.applyToOccurrences(
      occurrences,
      TaskFilter(
        range: DateTimeRange(
          start: DateTime(2026, 9, 22),
          end: DateTime(2026, 9, 22),
        ),
      ),
    );
    expect(r, isEmpty);
  });

  test('completion status = completed keeps only completed occurrences', () {
    final r = service.applyToOccurrences(
      occurrences,
      const TaskFilter(completionStatus: CompletionStatus.completed),
    );
    expect(r.length, 1);
    expect(r.single.task.id, 'a');
    expect(r.single.scheduledAt, DateTime(2026, 9, 16, 8));
  });

  test('completion status = pending drops completed occurrences', () {
    final r = service.applyToOccurrences(
      occurrences,
      const TaskFilter(completionStatus: CompletionStatus.pending),
    );
    // Everything except the Sep 16 firing of task a.
    expect(r.map((o) => o.task.id), ['a', 'b', 'c', 'd']);
  });

  test('combined filter (category + frequency) narrows correctly', () {
    final r = service.applyToOccurrences(
      occurrences,
      const TaskFilter(categoryId: 'personal', frequency: Frequency.once),
    );
    expect(r.map((o) => o.task.id), ['d']);
  });
}
