import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/shared/providers.dart';
import '../domain/entity/notification_source.dart';
import 'providers.dart';

/// Subscribes to foreground FCM messages and writes them to the notifications
/// log. Attached to the app lifecycle via `ref.watch(fcmListenerProvider)` in
/// [RoutinoApp] — Riverpod keeps it alive.
///
/// Background FCM messages (app killed / in background) go to the system tray
/// via Android's default handling; when the user re-opens the app, only
/// foreground pushes get logged. A dedicated background handler could be added
/// later, but for a 2-3 user private app this is enough.
final fcmListenerProvider = Provider<void>((ref) {
  final messaging = ref.watch(firebaseMessagingProvider);

  final sub = messaging.onTokenRefresh.listen((_) {
    // Placeholder — no backend to notify yet. Wire this up when a server
    // starts sending pushes.
  });
  ref.onDispose(sub.cancel);

  final msgSub = FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
    final repo = ref.read(notificationLogRepositoryProvider);
    if (repo == null) return;
    final n = msg.notification;
    repo.logOneOff(
      title: n?.title ?? msg.data['title']?.toString() ?? 'Notification',
      body: n?.body ?? msg.data['body']?.toString() ?? '',
      source: NotificationSource.fcm,
      taskId: msg.data['taskId']?.toString(),
    );
  });
  ref.onDispose(msgSub.cancel);
});
