import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/config/app_config.dart';
import '../model/task_completion_model.dart';
import '../model/task_model.dart';

/// Talks directly to Firestore. Repository catches exceptions.
class TaskRemoteDataSource {
  TaskRemoteDataSource({
    required FirebaseFirestore firestore,
    required String userId,
  })  : _firestore = firestore,
        _userId = userId;

  final FirebaseFirestore _firestore;
  final String _userId;

  CollectionReference<Map<String, dynamic>> get _tasks => _firestore
      .collection(AppConfig.usersCollection)
      .doc(_userId)
      .collection(AppConfig.tasksSubcollection);

  CollectionReference<Map<String, dynamic>> get _occurrences => _firestore
      .collection(AppConfig.usersCollection)
      .doc(_userId)
      .collection(AppConfig.occurrencesSubcollection);

  Stream<List<TaskModel>> watchTasks() => _tasks
      .where('active', isEqualTo: true)
      .snapshots()
      .map((snap) => snap.docs.map(TaskModel.fromDoc).toList());

  Future<TaskModel> getTask(String id) async {
    final doc = await _tasks.doc(id).get();
    return TaskModel.fromDoc(doc);
  }

  Future<TaskModel> createTask(TaskModel model) async {
    final ref = _tasks.doc();
    final withId = TaskModel(
      id: ref.id,
      title: model.title,
      description: model.description,
      categoryId: model.categoryId,
      anchorDate: model.anchorDate,
      time: model.time,
      frequency: model.frequency,
      weekdays: model.weekdays,
      daysOfMonth: model.daysOfMonth,
      active: model.active,
      createdAt: model.createdAt,
      updatedAt: model.updatedAt,
    );
    await ref.set(withId.toFirestore());
    return withId;
  }

  Future<void> updateTask(TaskModel model) =>
      _tasks.doc(model.id).set(model.toFirestore());

  Future<void> deleteTask(String id) async {
    // Delete task + its completions in one batch.
    final batch = _firestore.batch();
    batch.delete(_tasks.doc(id));

    final completions =
        await _occurrences.where('taskId', isEqualTo: id).get();
    for (final doc in completions.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Stream<List<TaskCompletionModel>> watchCompletions() => _occurrences
      .snapshots()
      .map((snap) => snap.docs.map(TaskCompletionModel.fromDoc).toList());

  Future<void> markOccurrenceCompleted(TaskCompletionModel completion) =>
      _occurrences.doc(completion.id).set(completion.toFirestore());

  Future<void> markOccurrenceIncomplete(String occurrenceId) =>
      _occurrences.doc(occurrenceId).delete();
}
