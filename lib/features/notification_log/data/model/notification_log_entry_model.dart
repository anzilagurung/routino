import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entity/notification_log_entry.dart';
import '../../domain/entity/notification_source.dart';

/// Firestore ↔ domain mapper for [NotificationLogEntry].
class NotificationLogEntryModel {
  const NotificationLogEntryModel({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.source,
    required this.taskId,
  });

  factory NotificationLogEntryModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return NotificationLogEntryModel(
      id: doc.id,
      title: (data['title'] ?? '') as String,
      body: (data['body'] ?? '') as String,
      scheduledAt:
          (data['scheduledAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      source: (data['source'] ?? 'reminder') as String,
      taskId: data['taskId'] as String?,
    );
  }

  final String id;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final String source;
  final String? taskId;

  NotificationLogEntry toDomain() => NotificationLogEntry(
        id: id,
        title: title,
        body: body,
        scheduledAt: scheduledAt,
        source: NotificationSource.fromStorage(source),
        taskId: taskId,
      );

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'body': body,
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'source': source,
        if (taskId != null) 'taskId': taskId,
      };
}
