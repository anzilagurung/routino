import 'package:flutter_test/flutter_test.dart';
import 'package:routino/features/task/domain/entity/recurrence.dart';
import 'package:routino/features/task/domain/service/recurrence_describer.dart';

void main() {
  const describer = RecurrenceDescriber();

  test('once', () {
    expect(describer.describe(const Recurrence.once()), 'One time');
  });

  test('daily', () {
    expect(describer.describe(const Recurrence.daily()), 'Every day');
  });

  test('weekly single day', () {
    expect(
      describer.describe(const Recurrence.weekly(weekdays: {DateTime.monday})),
      'Every Monday',
    );
  });

  test('weekly two days uses "and"', () {
    expect(
      describer.describe(const Recurrence.weekly(
        weekdays: {DateTime.monday, DateTime.thursday},
      )),
      'Every Monday and Thursday',
    );
  });

  test('monthly ordinals', () {
    expect(
      describer.describe(const Recurrence.monthly(daysOfMonth: {5, 15})),
      'Every month on the 5th and 15th',
    );
  });

  test('monthly three ordinals uses Oxford comma', () {
    expect(
      describer.describe(const Recurrence.monthly(daysOfMonth: {1, 15, 25})),
      'Every month on the 1st, 15th, and 25th',
    );
  });
}
