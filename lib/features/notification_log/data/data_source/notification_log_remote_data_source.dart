import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/config/app_config.dart';
import '../model/notification_log_entry_model.dart';

/// Firestore-facing code for the notifications-history collection.
class NotificationLogRemoteDataSource {
  NotificationLogRemoteDataSource({
    required FirebaseFirestore firestore,
    required String userId,
  })  : _firestore = firestore,
        _userId = userId;

  final FirebaseFirestore _firestore;
  final String _userId;

  CollectionReference<Map<String, dynamic>> get _collection => _firestore
      .collection(AppConfig.usersCollection)
      .doc(_userId)
      .collection(AppConfig.notificationsSubcollection);

  Stream<List<NotificationLogEntryModel>> watch() => _collection
      .orderBy('scheduledAt', descending: true)
      .limit(200)
      .snapshots()
      .map(
        (snap) => snap.docs.map(NotificationLogEntryModel.fromDoc).toList(),
      );

  /// Writes a batch of entries using deterministic ids so re-scheduling a
  /// task's window doesn't create duplicates.
  Future<void> upsertBatch(List<NotificationLogEntryModel> entries) async {
    if (entries.isEmpty) return;
    final batch = _firestore.batch();
    for (final entry in entries) {
      batch.set(_collection.doc(entry.id), entry.toFirestore());
    }
    await batch.commit();
  }

  Future<void> add(NotificationLogEntryModel entry) =>
      _collection.doc(entry.id).set(entry.toFirestore());

  Future<void> deleteByTaskId(String taskId) async {
    final snap = await _collection.where('taskId', isEqualTo: taskId).get();
    if (snap.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  /// Deletes only entries with `scheduledAt` in the future — used on task
  /// edit/delete so the user's delivered history stays intact. Filters
  /// in-memory to avoid a composite index (`taskId` + `scheduledAt`).
  Future<void> deleteUpcomingByTaskId(String taskId) async {
    final snap = await _collection.where('taskId', isEqualTo: taskId).get();
    if (snap.docs.isEmpty) return;
    final now = DateTime.now();
    final batch = _firestore.batch();
    var toDelete = 0;
    for (final doc in snap.docs) {
      final scheduled = (doc.data()['scheduledAt'] as Timestamp?)?.toDate();
      if (scheduled != null && scheduled.isAfter(now)) {
        batch.delete(doc.reference);
        toDelete++;
      }
    }
    if (toDelete > 0) await batch.commit();
  }

  Future<void> delete(String id) => _collection.doc(id).delete();

  Future<void> clear() async {
    // Deletes in pages — Firestore batches cap at 500 writes.
    while (true) {
      final snap = await _collection.limit(400).get();
      if (snap.docs.isEmpty) return;
      final batch = _firestore.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }
}
