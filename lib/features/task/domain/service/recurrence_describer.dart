import '../../../../core/utils/date_formatter.dart';
import '../entity/recurrence.dart';

/// Turns a [Recurrence] into a human-readable sentence for the Details screen.
///
/// Examples:
///   Recurrence.once()               → "One time"
///   Recurrence.daily()              → "Every day"
///   Recurrence.weekly({Mon, Thu})   → "Every Monday and Thursday"
///   Recurrence.monthly({5, 15})     → "Every month on the 5th and 15th"
class RecurrenceDescriber {
  const RecurrenceDescriber();

  String describe(Recurrence recurrence) {
    return recurrence.when(
      once: () => 'One time',
      daily: () => 'Every day',
      weekly: (weekdays) {
        if (weekdays.isEmpty) return 'Weekly';
        final sorted = weekdays.toList()..sort();
        final names = sorted.map(DateFormatter.fullWeekday).toList();
        return 'Every ${_joinWithAnd(names)}';
      },
      monthly: (days) {
        if (days.isEmpty) return 'Monthly';
        final sorted = days.toList()..sort();
        final ordinals = sorted.map(DateFormatter.ordinal).toList();
        return 'Every month on the ${_joinWithAnd(ordinals)}';
      },
    );
  }

  String _joinWithAnd(List<String> parts) {
    if (parts.length == 1) return parts.first;
    if (parts.length == 2) return '${parts[0]} and ${parts[1]}';
    final head = parts.sublist(0, parts.length - 1).join(', ');
    return '$head, and ${parts.last}';
  }
}
