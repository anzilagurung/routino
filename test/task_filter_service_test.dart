import 'package:flutter_test/flutter_test.dart';
import 'package:routino/features/task/domain/entity/frequency.dart';
import 'package:routino/features/task/domain/entity/recurrence.dart';
import 'package:routino/features/task/domain/entity/task.dart';
import 'package:routino/features/task/domain/entity/task_filter.dart';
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

  final tasks = [
    make(
      id: 'a',
      frequency: Frequency.daily,
      categoryId: 'health',
      anchor: DateTime(2026, 9, 16),
    ),
    make(
      id: 'b',
      frequency: Frequency.weekly,
      categoryId: 'personal',
      anchor: DateTime(2026, 9, 20),
    ),
    make(
      id: 'c',
      frequency: Frequency.monthly,
      categoryId: 'finance',
      anchor: DateTime(2026, 10, 5),
    ),
    make(
      id: 'd',
      frequency: Frequency.once,
      categoryId: 'personal',
      anchor: DateTime(2026, 12, 1),
    ),
  ];

  test('no filter → returns everything', () {
    expect(service.apply(tasks, TaskFilter.empty).length, 4);
  });

  test('frequency filter', () {
    final r = service.apply(
      tasks,
      const TaskFilter(frequency: Frequency.weekly),
    );
    expect(r.map((t) => t.id), ['b']);
  });

  test('category filter', () {
    final r = service.apply(tasks, const TaskFilter(categoryId: 'personal'));
    expect(r.map((t) => t.id), ['b', 'd']);
  });

  test('single day filter matches only tasks anchored on that day', () {
    // Anchor-based: filtering Sep 16 matches only tasks whose set date IS
    // Sep 16, regardless of whether other tasks' recurrences also fire
    // that day.
    final r = service.apply(
      tasks,
      TaskFilter(
        range: DateTimeRange(
          start: DateTime(2026, 9, 16),
          end: DateTime(2026, 9, 16),
        ),
      ),
    );
    expect(r.map((t) => t.id), ['a']);
  });

  test('date range filter matches tasks whose anchor is inside the range', () {
    final r = service.apply(
      tasks,
      TaskFilter(
        range: DateTimeRange(
          start: DateTime(2026, 9, 1),
          end: DateTime(2026, 10, 31),
        ),
      ),
    );
    // a=Sep16, b=Sep20, c=Oct5 are inside; d=Dec1 is outside.
    expect(r.map((t) => t.id), ['a', 'b', 'c']);
  });

  test('combined filter (category + frequency)', () {
    final r = service.apply(
      tasks,
      const TaskFilter(categoryId: 'personal', frequency: Frequency.once),
    );
    expect(r.map((t) => t.id), ['d']);
  });

  test('date filter does NOT expand recurring tasks into occurrences', () {
    // Filtering Sep 20 must NOT include daily task "a" (anchor Sep 16) just
    // because its daily recurrence fires on Sep 20. Only anchor Sep 20
    // matches — that's task "b".
    final r = service.apply(
      tasks,
      TaskFilter(
        range: DateTimeRange(
          start: DateTime(2026, 9, 20),
          end: DateTime(2026, 9, 20),
        ),
      ),
    );
    expect(r.map((t) => t.id), ['b']);
  });

  test('single day filter does NOT bleed into the next day', () {
    // Regression: an earlier off-by-one silently extended the window by a
    // day. Filtering Sep 22 (no task anchored there) must return nothing.
    final r = service.apply(
      tasks,
      TaskFilter(
        range: DateTimeRange(
          start: DateTime(2026, 9, 22),
          end: DateTime(2026, 9, 22),
        ),
      ),
    );
    expect(r, isEmpty);
  });

  test('range end day is inclusive', () {
    // Range Sep 20 → Sep 20 must match anchor Sep 20 exactly. A previous
    // half-open construction skipped the end day for same-day ranges.
    final r = service.apply(
      tasks,
      TaskFilter(
        range: DateTimeRange(
          start: DateTime(2026, 9, 20),
          end: DateTime(2026, 9, 20),
        ),
      ),
    );
    expect(r.map((t) => t.id), ['b']);
  });

  test('range that spans multiple anchors returns them in insertion order', () {
    // Sep 16 (a) through Sep 20 (b) — both anchors included.
    final r = service.apply(
      tasks,
      TaskFilter(
        range: DateTimeRange(
          start: DateTime(2026, 9, 16),
          end: DateTime(2026, 9, 20),
        ),
      ),
    );
    expect(r.map((t) => t.id), ['a', 'b']);
  });
}
