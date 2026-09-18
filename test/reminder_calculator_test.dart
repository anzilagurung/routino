import 'package:flutter_test/flutter_test.dart';
import 'package:routino/features/task/domain/entity/frequency.dart';
import 'package:routino/features/task/domain/entity/recurrence.dart';
import 'package:routino/features/task/domain/entity/task.dart';
import 'package:routino/features/task/domain/entity/time_of_day_value.dart';
import 'package:routino/features/task/domain/service/reminder_calculator.dart';

void main() {
  const calc = ReminderCalculator();

  Task withRecurrence(Recurrence r) => Task(
        id: 't',
        title: 'x',
        description: '',
        categoryId: 'c',
        anchorDate: DateTime(2026, 9, 20),
        time: const TimeOfDayValue(hour: 16, minute: 0),
        recurrence: r,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

  test('daily → 10 minutes before', () {
    final t = withRecurrence(const Recurrence.daily());
    final r = calc.reminderFor(t, DateTime(2026, 9, 20, 8, 0));
    expect(r, DateTime(2026, 9, 20, 7, 50));
  });

  test('weekly → 30 minutes before', () {
    final t = withRecurrence(const Recurrence.weekly(weekdays: {1}));
    final r = calc.reminderFor(t, DateTime(2026, 9, 21, 11, 0));
    expect(r, DateTime(2026, 9, 21, 10, 30));
  });

  test('monthly → 1 day before, same time', () {
    final t = withRecurrence(const Recurrence.monthly(daysOfMonth: {15}));
    final r = calc.reminderFor(t, DateTime(2026, 9, 15, 10, 0));
    expect(r, DateTime(2026, 9, 14, 10, 0));
  });

  test('once → 12 hours before', () {
    final t = withRecurrence(const Recurrence.once());
    final r = calc.reminderFor(t, DateTime(2026, 9, 20, 16, 0));
    expect(r, DateTime(2026, 9, 20, 4, 0));
  });

  test('offsetFor returns the correct Duration per frequency', () {
    expect(calc.offsetFor(Frequency.daily), const Duration(minutes: 10));
    expect(calc.offsetFor(Frequency.weekly), const Duration(minutes: 30));
    expect(calc.offsetFor(Frequency.monthly), const Duration(days: 1));
    expect(calc.offsetFor(Frequency.once), const Duration(hours: 12));
  });

  test('late-followup offset is 1 hour', () {
    expect(calc.lateFollowupOffset, const Duration(hours: 1));
  });

  test('lateFollowupFor fires 1 hour after scheduledAt', () {
    final scheduled = DateTime(2026, 9, 20, 8, 0);
    expect(calc.lateFollowupFor(scheduled), DateTime(2026, 9, 20, 9, 0));
  });
}
