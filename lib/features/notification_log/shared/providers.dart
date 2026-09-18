import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/shared/providers.dart';
import '../data/data_source/notification_log_remote_data_source.dart';
import '../data/repository/notification_log_repository_impl.dart';
import '../domain/entity/notification_log_entry.dart';
import '../domain/repository/notification_log_repository.dart';

final notificationLogRemoteDataSourceProvider =
    Provider<NotificationLogRemoteDataSource?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  return NotificationLogRemoteDataSource(
    firestore: ref.watch(firestoreProvider),
    userId: userId,
  );
});

final notificationLogRepositoryProvider =
    Provider<NotificationLogRepository?>((ref) {
  final remote = ref.watch(notificationLogRemoteDataSourceProvider);
  if (remote == null) return null;
  return NotificationLogRepositoryImpl(remote);
});

/// Live stream of the user's notifications history. Emits an empty list
/// while signed out.
final notificationLogStreamProvider =
    StreamProvider<List<NotificationLogEntry>>((ref) {
  final repo = ref.watch(notificationLogRepositoryProvider);
  if (repo == null) return Stream.value(const []);
  return repo.watchEntries();
});
