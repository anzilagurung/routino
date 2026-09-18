import 'package:intl/intl.dart';
import 'package:nepali_utils/nepali_utils.dart';

/// One place for AD/BS date and time formatting.
///
/// Storage is always canonical `DateTime` (device local — we never persist
/// BS). BS is a display concern; conversion happens here on read.
class DateFormatter {
  const DateFormatter._();

  static final DateFormat _adFormat = DateFormat('MMM d yyyy');
  static final DateFormat _timeFormat = DateFormat('h:mm a');
  static final DateFormat _dateTimeFormat = DateFormat('MMM d, yyyy • h:mm a');

  /// e.g. `Sep 16 2026`. Suffix omitted — Gregorian month names make the
  /// calendar unambiguous, and everywhere we display an AD date it's
  /// either standalone or paired with the BS date (which uses Nepali month
  /// names) so no user could confuse them.
  static String formatAd(DateTime date) => _adFormat.format(date);

  /// e.g. `Bhadra 31 2083`. Nepali month names make the BS calendar
  /// unambiguous — the `BS` suffix is redundant.
  static String formatBs(DateTime date) {
    final nepaliDate = date.toNepaliDateTime();
    final monthName = NepaliDateFormat('MMMM', Language.english)
        .format(nepaliDate);
    return '$monthName ${nepaliDate.day} ${nepaliDate.year}';
  }

  /// e.g. `Sep 16 2026  •  Bhadra 31 2083`.
  static String formatAdAndBs(DateTime date) =>
      '${formatAd(date)}  •  ${formatBs(date)}';

  /// e.g. `Sep 16 2026 (Bhadra 31 2083)` — compact form used in-line where
  /// the BS date accompanies the AD as parenthetical context.
  static String formatAdWithBs(DateTime date) =>
      '${formatAd(date)} (${formatBs(date)})';

  /// e.g. `4:30 PM`.
  static String formatTime(DateTime date) => _timeFormat.format(date);

  /// e.g. `4:30 PM`.
  static String formatTimeOfDay(int hour, int minute) {
    final dt = DateTime(2000, 1, 1, hour, minute);
    return _timeFormat.format(dt);
  }

  /// e.g. `Sep 16, 2026 • 4:30 PM`.
  static String formatDateTime(DateTime date) => _dateTimeFormat.format(date);

  /// Short weekday name — `Mon`, `Tue`…
  static String shortWeekday(int weekday) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[weekday - 1];
  }

  /// Full weekday name — `Monday`, `Tuesday`…
  static String fullWeekday(int weekday) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[weekday - 1];
  }

  /// Ordinal suffix — 1st, 2nd, 3rd, 4th…
  static String ordinal(int n) {
    if (n >= 11 && n <= 13) return '${n}th';
    switch (n % 10) {
      case 1:
        return '${n}st';
      case 2:
        return '${n}nd';
      case 3:
        return '${n}rd';
      default:
        return '${n}th';
    }
  }
}
