import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entity/task_completion.dart';

class TaskCompletionModel {
  const TaskCompletionModel({
    required this.id,
    required this.taskId,
    required this.scheduledAt,
    required this.completedAt,
  });

  factory TaskCompletionModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return TaskCompletionModel(
      id: doc.id,
      taskId: (data['taskId'] ?? '') as String,
      scheduledAt:
          (data['scheduledAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      completedAt:
          (data['completedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  final String id;
  final String taskId;
  final DateTime scheduledAt;
  final DateTime completedAt;

  TaskCompletion toDomain() => TaskCompletion(
        id: id,
        taskId: taskId,
        scheduledAt: scheduledAt,
        completedAt: completedAt,
      );

  Map<String, dynamic> toFirestore() => {
        'taskId': taskId,
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'completedAt': Timestamp.fromDate(completedAt),
      };
}
