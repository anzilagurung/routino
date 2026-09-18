/// Where a logged notification originated.
///
/// - `reminder` — a local scheduled pre-reminder (10min / 30min / 1d / 12h before)
/// - `lateFollowup` — the 1-hour post-task nudge
/// - `fcm` — a Firebase Cloud Messaging push received from the backend
enum NotificationSource {
  reminder,
  lateFollowup,
  fcm;

  String get label {
    switch (this) {
      case NotificationSource.reminder:
        return 'Reminder';
      case NotificationSource.lateFollowup:
        return 'Follow-up';
      case NotificationSource.fcm:
        return 'Push';
    }
  }

  static NotificationSource fromStorage(String? value) {
    return NotificationSource.values.firstWhere(
      (s) => s.name == value,
      orElse: () => NotificationSource.reminder,
    );
  }
}
