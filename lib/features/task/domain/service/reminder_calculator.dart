import '../../../../core/config/app_config.dart';
import '../entity/frequency.dart';
import '../entity/task.dart';

/// Computes the reminder datetime for a task's scheduled occurrence.
///
/// The offsets are per-frequency and defined in [AppConfig]:
///   - daily   → 10 minutes before
///   - weekly  → 30 minutes before
///   - monthly → 1 day before
///   - once    → 12 hours before
class ReminderCalculator {
  const ReminderCalculator();

  /// How long after the scheduled time we send the single follow-up nudge
  /// if the occurrence is still unchecked.
  Duration get lateFollowupOffset => AppConfig.lateFollowupOffset;

  DateTime reminderFor(Task task, DateTime scheduledAt) =>
      scheduledAt.subtract(offsetFor(task.recurrence.frequency));

  /// When to fire the late-follow-up for a given occurrence.
  DateTime lateFollowupFor(DateTime scheduledAt) =>
      scheduledAt.add(AppConfig.lateFollowupOffset);

  Duration offsetFor(Frequency frequency) {
    switch (frequency) {
      case Frequency.daily:
        return AppConfig.dailyReminderOffset;
      case Frequency.weekly:
        return AppConfig.weeklyReminderOffset;
      case Frequency.monthly:
        return AppConfig.monthlyReminderOffset;
      case Frequency.once:
        return AppConfig.oneTimeReminderOffset;
    }
  }

  /// Human-readable summary — e.g. "10 minutes before", "1 day before".
  String humanReadable(Frequency frequency) {
    switch (frequency) {
      case Frequency.daily:
        return '10 minutes before';
      case Frequency.weekly:
        return '30 minutes before';
      case Frequency.monthly:
        return '1 day before';
      case Frequency.once:
        return '12 hours before';
    }
  }
}
