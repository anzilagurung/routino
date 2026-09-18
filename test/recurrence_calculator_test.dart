import 'package:flutter_test/flutter_test.dart';
import 'package:routino/features/task/domain/entity/recurrence.dart';
import 'package:routino/features/task/domain/entity/task.dart';
import 'package:routino/features/task/domain/entity/time_of_day_value.dart';
import 'package:routino/features/task/domain/service/recurrence_calculator.dart';

void main() {
  const calc = RecurrenceCalculator();

  Task task({
    required DateTime anchor,
    required TimeOfDayValue time,
    required Recurrence recurrence,
  }) {
    return Task(
      id: 't1',
      title: 'Task',
      description: '',
      categoryId: 'c1',
      anchorDate: anchor,
      time: time,
      recurrence: recurrence,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );
  }

  group('once', () {
    test('returns the anchor when in the future', () {
      final t = task(
        anchor: DateTime(2026, 9, 20),
        time: const TimeOfDayValue(hour: 16, minute: 0),
        recurrence: const Recurrence.once(),
      );
      final results = calc.nextOccurrences(
        t,
        from: DateTime(2026, 9, 1),
      );
      expect(results, [DateTime(2026, 9, 20, 16)]);
    });

    test('returns empty when the anchor is past', () {
      final t = task(
        anchor: DateTime(2020, 1, 1),
        time: const TimeOfDayValue(hour: 8, minute: 0),
        recurrence: const Recurrence.once(),
      );
      final results = calc.nextOccurrences(
        t,
        from: DateTime(2026, 1, 1),
      );
      expect(results, isEmpty);
    });
  });

  group('daily', () {
    test('produces N consecutive days at the fixed time', () {
      final t = task(
        anchor: DateTime(2026, 9, 16),
        time: const TimeOfDayValue(hour: 8, minute: 0),
        recurrence: const Recurrence.daily(),
      );
      final results =
          calc.nextOccurrences(t, from: DateTime(2026, 9, 16), count: 3);
      expect(results, [
        DateTime(2026, 9, 16, 8),
        DateTime(2026, 9, 17, 8),
        DateTime(2026, 9, 18, 8),
      ]);
    });
  });

  group('weekly', () {
    test('picks the requested weekdays only (Mon + Thu)', () {
      // 2026-09-14 is a Monday.
      final t = task(
        anchor: DateTime(2026, 9, 14),
        time: const TimeOfDayValue(hour: 11, minute: 0),
        recurrence: const Recurrence.weekly(
          weekdays: {DateTime.monday, DateTime.thursday},
        ),
      );
      final results =
          calc.nextOccurrences(t, from: DateTime(2026, 9, 14), count: 4);
      expect(results, [
        DateTime(2026, 9, 14, 11),
        DateTime(2026, 9, 17, 11),
        DateTime(2026, 9, 21, 11),
        DateTime(2026, 9, 24, 11),
      ]);
    });

    test('empty weekdays returns nothing', () {
      final t = task(
        anchor: DateTime(2026, 9, 14),
        time: const TimeOfDayValue(hour: 11, minute: 0),
        recurrence: const Recurrence.weekly(weekdays: <int>{}),
      );
      expect(calc.nextOccurrences(t, from: DateTime(2026, 9, 14)), isEmpty);
    });
  });

  group('monthly', () {
    test('picks the requested day-of-month', () {
      final t = task(
        anchor: DateTime(2026, 9, 1),
        time: const TimeOfDayValue(hour: 10, minute: 0),
        recurrence: const Recurrence.monthly(daysOfMonth: {5}),
      );
      final results =
          calc.nextOccurrences(t, from: DateTime(2026, 9, 1), count: 3);
      expect(results, [
        DateTime(2026, 9, 5, 10),
        DateTime(2026, 10, 5, 10),
        DateTime(2026, 11, 5, 10),
      ]);
    });

    test('skips day 31 in months without a 31st', () {
      // Feb 2027 has 28 days.
      final t = task(
        anchor: DateTime(2027, 1, 1),
        time: const TimeOfDayValue(hour: 10, minute: 0),
        recurrence: const Recurrence.monthly(daysOfMonth: {31}),
      );
      final results = calc.nextOccurrences(
        t,
        from: DateTime(2027, 1, 1),
        count: 3,
      );
      // Jan, Mar, May all have 31 days.
      expect(results, [
        DateTime(2027, 1, 31, 10),
        DateTime(2027, 3, 31, 10),
        DateTime(2027, 5, 31, 10),
      ]);
    });

    test('multiple days per month are returned in order', () {
      final t = task(
        anchor: DateTime(2026, 9, 1),
        time: const TimeOfDayValue(hour: 10, minute: 0),
        recurrence: const Recurrence.monthly(daysOfMonth: {5, 15}),
      );
      final results =
          calc.nextOccurrences(t, from: DateTime(2026, 9, 1), count: 4);
      expect(results, [
        DateTime(2026, 9, 5, 10),
        DateTime(2026, 9, 15, 10),
        DateTime(2026, 10, 5, 10),
        DateTime(2026, 10, 15, 10),
      ]);
    });
  });

  group('occurrencesUpTo', () {
    test('once → returns the anchor if it is within range', () {
      final t = task(
        anchor: DateTime(2026, 9, 18),
        time: const TimeOfDayValue(hour: 7, minute: 0),
        recurrence: const Recurrence.once(),
      );
      final results = calc.occurrencesUpTo(t, until: DateTime(2026, 9, 20));
      expect(results, [DateTime(2026, 9, 18, 7)]);
    });

    test('anchor after `until` → empty', () {
      final t = task(
        anchor: DateTime(2026, 12, 1),
        time: const TimeOfDayValue(hour: 8, minute: 0),
        recurrence: const Recurrence.daily(),
      );
      final results = calc.occurrencesUpTo(t, until: DateTime(2026, 9, 20));
      expect(results, isEmpty);
    });

    test('daily → every day from anchor through `until` inclusive', () {
      // Regression case for the reporter: daily task anchored Sep 17,
      // viewed on Sep 18, should yield both Sep 17 and Sep 18 cards.
      final t = task(
        anchor: DateTime(2026, 9, 17),
        time: const TimeOfDayValue(hour: 6, minute: 30),
        recurrence: const Recurrence.daily(),
      );
      final results = calc.occurrencesUpTo(
        t,
        until: DateTime(2026, 9, 18, 23, 59, 59),
      );
      expect(results, [
        DateTime(2026, 9, 17, 6, 30),
        DateTime(2026, 9, 18, 6, 30),
      ]);
    });

    test('weekly → only fires on selected weekdays', () {
      // 2026-09-14 is a Monday. Weekdays Mon+Thu, range Sep 14 → Sep 24
      // should yield Sep 14, 17, 21, 24.
      final t = task(
        anchor: DateTime(2026, 9, 14),
        time: const TimeOfDayValue(hour: 11, minute: 0),
        recurrence: const Recurrence.weekly(
          weekdays: {DateTime.monday, DateTime.thursday},
        ),
      );
      final results = calc.occurrencesUpTo(
        t,
        until: DateTime(2026, 9, 24, 23, 59, 59),
      );
      expect(results, [
        DateTime(2026, 9, 14, 11),
        DateTime(2026, 9, 17, 11),
        DateTime(2026, 9, 21, 11),
        DateTime(2026, 9, 24, 11),
      ]);
    });

    test('monthly → only fires on selected days-of-month', () {
      final t = task(
        anchor: DateTime(2026, 9, 1),
        time: const TimeOfDayValue(hour: 10, minute: 0),
        recurrence: const Recurrence.monthly(daysOfMonth: {5, 20}),
      );
      final results = calc.occurrencesUpTo(
        t,
        until: DateTime(2026, 11, 15),
      );
      expect(results, [
        DateTime(2026, 9, 5, 10),
        DateTime(2026, 9, 20, 10),
        DateTime(2026, 10, 5, 10),
        DateTime(2026, 10, 20, 10),
        DateTime(2026, 11, 5, 10),
      ]);
    });

    test('daily with same-day `until` returns the single anchor firing', () {
      final t = task(
        anchor: DateTime(2026, 9, 18),
        time: const TimeOfDayValue(hour: 8, minute: 0),
        recurrence: const Recurrence.daily(),
      );
      final results = calc.occurrencesUpTo(
        t,
        until: DateTime(2026, 9, 18, 23, 59, 59),
      );
      expect(results, [DateTime(2026, 9, 18, 8)]);
    });

    test('weekly with empty weekdays returns empty', () {
      final t = task(
        anchor: DateTime(2026, 9, 14),
        time: const TimeOfDayValue(hour: 11, minute: 0),
        recurrence: const Recurrence.weekly(weekdays: <int>{}),
      );
      final results =
          calc.occurrencesUpTo(t, until: DateTime(2026, 9, 30));
      expect(results, isEmpty);
    });
  });
}
