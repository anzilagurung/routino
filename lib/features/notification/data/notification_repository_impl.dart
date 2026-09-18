import 'package:dartz/dartz.dart' hide Task;
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/config/app_config.dart';
import '../../../core/error/app_exception.dart';
import '../../task/domain/entity/task.dart';
import '../../task/domain/service/recurrence_calculator.dart';
import '../../task/domain/service/reminder_calculator.dart';
import '../domain/repository/notification_repository.dart';
import 'notification_id_generator.dart';

/// `flutter_local_notifications`-backed implementation.
///
/// Notification IDs are derived from `TaskOccurrence.id` via
/// [NotificationIdGenerator]. To cancel notifications for a task we re-derive
/// its next-N occurrence IDs and cancel each — no separate index needed.
class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl({
    FlutterLocalNotificationsPlugin? plugin,
    RecurrenceCalculator? recurrence,
    ReminderCalculator? reminder,
    NotificationIdGenerator? idGenerator,
  })  : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
        _recurrence = recurrence ?? const RecurrenceCalculator(),
        _reminder = reminder ?? const ReminderCalculator(),
        _idGenerator = idGenerator ?? const NotificationIdGenerator();

  final FlutterLocalNotificationsPlugin _plugin;
  final RecurrenceCalculator _recurrence;
  final ReminderCalculator _reminder;
  final NotificationIdGenerator _idGenerator;

  static const _channelId = 'routino_reminders';
  static const _channelName = 'Routino reminders';
  static const _channelDescription = 'Reminders for your tasks and routines.';

  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized) return;

    tzdata.initializeTimeZones();
    try {
      final localName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localName));
    } catch (_) {
      // Fallback: leave the default (UTC). Reminders will still fire, just
      // in UTC-shifted local time. Not fatal.
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    final status = await Permission.notification.request();

    // Android 12+ needs SCHEDULE_EXACT_ALARM separately for exact-timing
    // reminders. permission_handler surfaces it as scheduleExactAlarm.
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Ignore result — some devices don't expose this permission, that's
      // fine, we fall back to inexact.
      await Permission.scheduleExactAlarm.request();
    }

    final iosPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
    if (iosPlugin != null) {
      await iosPlugin.requestPermissions(alert: true, badge: true, sound: true);
    }

    return status.isGranted;
  }

  @override
  Future<bool> hasPermission() async =>
      (await Permission.notification.status).isGranted;

  @override
  Future<Either<AppException, Unit>> scheduleForTask(Task task) async {
    try {
      await _scheduleWindow(task);
      return const Right(unit);
    } catch (e) {
      return Left(AppException.notificationScheduling(e.toString()));
    }
  }

  @override
  Future<Either<AppException, Unit>> rescheduleForTask(Task task) async {
    try {
      await _cancelWindow(task);
      await _scheduleWindow(task);
      return const Right(unit);
    } catch (e) {
      return Left(AppException.notificationScheduling(e.toString()));
    }
  }

  @override
  Future<Either<AppException, Unit>> cancelForTask(String taskId) async {
    try {
      // We don't know the task's recurrence here, so cancel by looking up
      // every pending notification and dropping the ones whose payload
      // starts with taskId. Payload format: `{taskId}#{occurrenceKey}` for
      // pre-reminders, `{taskId}#{occurrenceKey}#late` for follow-ups.
      final pending = await _plugin.pendingNotificationRequests();
      for (final req in pending) {
        if (req.payload != null && req.payload!.startsWith('$taskId#')) {
          await _plugin.cancel(req.id);
        }
      }
      return const Right(unit);
    } catch (e) {
      return Left(AppException.notificationScheduling(e.toString()));
    }
  }

  @override
  Future<Either<AppException, Unit>> cancelForOccurrence({
    required String taskId,
    required DateTime scheduledAt,
  }) async {
    try {
      final occId = _occurrenceKey(taskId, scheduledAt);
      await _plugin.cancel(_idGenerator.forOccurrenceId(occId));
      await _plugin.cancel(_idGenerator.forOccurrenceId('$occId#late'));
      return const Right(unit);
    } catch (e) {
      return Left(AppException.notificationScheduling(e.toString()));
    }
  }

  /// Reconstructs the deterministic occurrence key used by
  /// [TaskOccurrence.id]. Kept in sync with that class.
  String _occurrenceKey(String taskId, DateTime dt) {
    String pad(int v, [int w = 2]) => v.toString().padLeft(w, '0');
    return '$taskId#${pad(dt.year, 4)}${pad(dt.month)}${pad(dt.day)}'
        '${pad(dt.hour)}${pad(dt.minute)}';
  }

  @override
  Future<Either<AppException, Unit>> cancelAll() async {
    try {
      await _plugin.cancelAll();
      return const Right(unit);
    } catch (e) {
      return Left(AppException.notificationScheduling(e.toString()));
    }
  }

  @override
  Future<Either<AppException, Unit>> rescheduleAll(List<Task> tasks) async {
    try {
      await _plugin.cancelAll();
      for (final task in tasks.where((t) => t.active)) {
        await _scheduleWindow(task);
      }
      return const Right(unit);
    } catch (e) {
      return Left(AppException.notificationScheduling(e.toString()));
    }
  }

  // ---- internals -------------------------------------------------------

  Future<void> _scheduleWindow(Task task) async {
    final occurrences = _recurrence.nextOccurrenceEntities(
      task,
      count: AppConfig.recurringSchedulingWindow,
    );
    final now = DateTime.now();

    for (final occurrence in occurrences) {
      // 1. Pre-reminder (existing).
      final reminderAt = _reminder.reminderFor(task, occurrence.scheduledAt);
      if (!reminderAt.isBefore(now)) {
        await _plugin.zonedSchedule(
          _idGenerator.forOccurrence(occurrence),
          task.title,
          _bodyFor(task, occurrence.scheduledAt),
          tz.TZDateTime.from(reminderAt, tz.local),
          _notificationDetails(),
          payload: occurrence.id,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: null,
        );
      }

      // 2. 1-hour late follow-up (new). Fires only if the pre-reminder or
      // the scheduled time itself didn't prompt the user to check the box.
      // Actual "still not completed?" check happens at tap-time —
      // completion cancels this notification via cancelForOccurrence.
      final lateAt = _reminder.lateFollowupFor(occurrence.scheduledAt);
      if (!lateAt.isBefore(now)) {
        await _plugin.zonedSchedule(
          _idGenerator.forOccurrenceLate(occurrence),
          'Still to do: ${task.title}',
          _lateBodyFor(occurrence.scheduledAt),
          tz.TZDateTime.from(lateAt, tz.local),
          _notificationDetails(),
          payload: '${occurrence.id}#late',
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: null,
        );
      }
    }
  }

  Future<void> _cancelWindow(Task task) async {
    final occurrences = _recurrence.nextOccurrenceEntities(
      task,
      count: AppConfig.recurringSchedulingWindow,
    );
    for (final occurrence in occurrences) {
      await _plugin.cancel(_idGenerator.forOccurrence(occurrence));
      await _plugin.cancel(_idGenerator.forOccurrenceLate(occurrence));
    }
    // Also sweep the pending list in case the recurrence *changed* — the
    // new next-N may not overlap the old next-N. Both pre-reminder and
    // #late payloads start with '{taskId}#', so this catches everything.
    final pending = await _plugin.pendingNotificationRequests();
    for (final req in pending) {
      if (req.payload != null && req.payload!.startsWith('${task.id}#')) {
        await _plugin.cancel(req.id);
      }
    }
  }

  NotificationDetails _notificationDetails() {
    const android = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
    );
    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return const NotificationDetails(android: android, iOS: ios);
  }

  /// Body used for the 1-hour follow-up. Past-tense, shorter — the user
  /// already saw the pre-reminder, so no need to repeat everything.
  String _lateBodyFor(DateTime scheduledAt) {
    final h = scheduledAt.hour;
    final m = scheduledAt.minute;
    final period = h >= 12 ? 'PM' : 'AM';
    final hour12 = h % 12 == 0 ? 12 : h % 12;
    final minute = m.toString().padLeft(2, '0');
    return 'Was scheduled for $hour12:$minute $period — '
        'mark it done when finished.';
  }

  String _bodyFor(Task task, DateTime scheduledAt) {
    final h = scheduledAt.hour;
    final m = scheduledAt.minute;
    final period = h >= 12 ? 'PM' : 'AM';
    final hour12 = h % 12 == 0 ? 12 : h % 12;
    final minute = m.toString().padLeft(2, '0');
    final desc =
        task.description.trim().isEmpty ? '' : ' — ${task.description}';
    return 'Scheduled for $hour12:$minute $period$desc';
  }
}
