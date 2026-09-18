import 'package:freezed_annotation/freezed_annotation.dart';

import 'frequency.dart';

part 'recurrence.freezed.dart';

/// Describes the *shape* of a recurrence — what days, what dates.
///
/// This is deliberately separated from the anchor DateTime + TimeOfDay so the
/// same object can be reused with different anchors (useful when generating
/// occurrences).
@freezed
abstract class Recurrence with _$Recurrence {
  const factory Recurrence.once() = _Once;
  const factory Recurrence.daily() = _Daily;

  /// [weekdays] uses `DateTime.monday` .. `DateTime.sunday` (1..7).
  const factory Recurrence.weekly({required Set<int> weekdays}) = _Weekly;

  /// [daysOfMonth] holds days of the month (1..31). Months without a given
  /// day (e.g. 31 in February) are skipped by the occurrence generator —
  /// see `RecurrenceCalculator`.
  const factory Recurrence.monthly({required Set<int> daysOfMonth}) = _Monthly;

  const Recurrence._();

  Frequency get frequency => when(
        once: () => Frequency.once,
        daily: () => Frequency.daily,
        weekly: (_) => Frequency.weekly,
        monthly: (_) => Frequency.monthly,
      );

  /// Whether this recurrence has any occurrences beyond the initial anchor.
  bool get isRecurring => frequency != Frequency.once;
}
