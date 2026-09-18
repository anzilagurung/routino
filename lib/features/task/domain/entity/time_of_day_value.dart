/// A wall-clock time of day, decoupled from Flutter's `TimeOfDay` so that the
/// domain layer stays UI-agnostic.
class TimeOfDayValue {
  const TimeOfDayValue({required this.hour, required this.minute})
      : assert(hour >= 0 && hour < 24, 'hour must be 0..23'),
        assert(minute >= 0 && minute < 60, 'minute must be 0..59');

  factory TimeOfDayValue.fromDateTime(DateTime dateTime) =>
      TimeOfDayValue(hour: dateTime.hour, minute: dateTime.minute);

  /// Encoded as `HH:mm` for Firestore. Robust to future format changes.
  factory TimeOfDayValue.fromStorage(String value) {
    final parts = value.split(':');
    return TimeOfDayValue(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
  }

  final int hour;
  final int minute;

  /// Applies this time to the given [date] (year/month/day) and returns a
  /// combined `DateTime`. Timezone stays whatever [date] already carried.
  DateTime applyTo(DateTime date) {
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  String toStorage() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is TimeOfDayValue && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);
}
