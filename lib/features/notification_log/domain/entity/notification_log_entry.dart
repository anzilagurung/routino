import 'package:freezed_annotation/freezed_annotation.dart';

import 'notification_source.dart';

part 'notification_log_entry.freezed.dart';

/// A single row in the in-app notifications history. One entry is written
/// for every scheduled local reminder / follow-up and for every FCM push.
///
/// `scheduledAt` is the moment the notification is intended to fire (for
/// local) or was received (for FCM). The UI treats entries with
/// `scheduledAt < now` as "delivered" and later ones as "upcoming".
@freezed
abstract class NotificationLogEntry with _$NotificationLogEntry {
  const factory NotificationLogEntry({
    required String id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required NotificationSource source,
    String? taskId,
  }) = _NotificationLogEntry;

  const NotificationLogEntry._();

  bool get isUpcoming => scheduledAt.isAfter(DateTime.now());
  bool get isDelivered => !isUpcoming;
}
