/// Application-wide configuration constants.
///
/// Keep this class free of runtime state — only compile-time constants belong
/// here. Anything backed by user preference lives under `features/settings`.
class AppConfig {
  const AppConfig._();

  static const String appName = 'Routino';
  static const String appTagline = 'Remember what matters.';

  /// Firestore top-level collection names.
  static const String usersCollection = 'users';
  static const String tasksSubcollection = 'tasks';
  static const String categoriesSubcollection = 'categories';
  static const String occurrencesSubcollection = 'occurrences';
  static const String notificationsSubcollection = 'notifications';

  /// Reminder offsets — hard-coded per PRD.
  static const Duration dailyReminderOffset = Duration(minutes: 10);
  static const Duration weeklyReminderOffset = Duration(minutes: 30);
  static const Duration monthlyReminderOffset = Duration(days: 1);
  static const Duration oneTimeReminderOffset = Duration(hours: 12);

  /// Grace period after a task's scheduled time before we nudge the user
  /// again with a single follow-up notification.
  static const Duration lateFollowupOffset = Duration(hours: 1);

  /// How many future occurrences of a recurring task to keep scheduled at any
  /// one time. The rolling window is refreshed on app start and whenever a
  /// scheduled reminder fires (see `NotificationScheduler`).
  static const int recurringSchedulingWindow = 30;
}
