import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entity/frequency.dart';
import '../../domain/entity/recurrence.dart';
import '../../domain/entity/task.dart';
import '../../domain/entity/time_of_day_value.dart';

/// Firestore ↔ domain mapper for [Task].
///
/// Firestore layout for a single task document:
/// ```
/// {
///   title, description, categoryId,
///   anchorDate: Timestamp,
///   time: "HH:mm",
///   frequency: "once" | "daily" | "weekly" | "monthly",
///   weekdays: [1..7]?,        // present when frequency == weekly
///   daysOfMonth: [1..31]?,    // present when frequency == monthly
///   active: bool,
///   createdAt, updatedAt: Timestamp,
/// }
/// ```
class TaskModel {
  const TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.anchorDate,
    required this.time,
    required this.frequency,
    required this.weekdays,
    required this.daysOfMonth,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TaskModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return TaskModel(
      id: doc.id,
      title: (data['title'] ?? '') as String,
      description: (data['description'] ?? '') as String,
      categoryId: (data['categoryId'] ?? '') as String,
      anchorDate:
          (data['anchorDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      time: (data['time'] ?? '00:00') as String,
      frequency: (data['frequency'] ?? 'once') as String,
      weekdays: List<int>.from((data['weekdays'] ?? const <int>[]) as List),
      daysOfMonth:
          List<int>.from((data['daysOfMonth'] ?? const <int>[]) as List),
      active: (data['active'] ?? true) as bool,
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt:
          (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  final String id;
  final String title;
  final String description;
  final String categoryId;
  final DateTime anchorDate;
  final String time;
  final String frequency;
  final List<int> weekdays;
  final List<int> daysOfMonth;
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;

  Task toDomain() {
    final freq = Frequency.fromStorage(frequency);
    final recurrence = switch (freq) {
      Frequency.once => const Recurrence.once(),
      Frequency.daily => const Recurrence.daily(),
      Frequency.weekly => Recurrence.weekly(weekdays: weekdays.toSet()),
      Frequency.monthly => Recurrence.monthly(daysOfMonth: daysOfMonth.toSet()),
    };
    return Task(
      id: id,
      title: title,
      description: description,
      categoryId: categoryId,
      anchorDate: anchorDate,
      time: TimeOfDayValue.fromStorage(time),
      recurrence: recurrence,
      createdAt: createdAt,
      updatedAt: updatedAt,
      active: active,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'description': description,
        'categoryId': categoryId,
        'anchorDate': Timestamp.fromDate(anchorDate),
        'time': time,
        'frequency': frequency,
        'weekdays': weekdays,
        'daysOfMonth': daysOfMonth,
        'active': active,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  /// Build a [TaskModel] from a domain [Task]. Used before writing to
  /// Firestore.
  static TaskModel fromDomain(Task task) {
    final weekdays = task.recurrence.maybeWhen(
      weekly: (w) => w.toList()..sort(),
      orElse: () => const <int>[],
    );
    final daysOfMonth = task.recurrence.maybeWhen(
      monthly: (d) => d.toList()..sort(),
      orElse: () => const <int>[],
    );
    return TaskModel(
      id: task.id,
      title: task.title,
      description: task.description,
      categoryId: task.categoryId,
      anchorDate: task.anchorDate,
      time: task.time.toStorage(),
      frequency: task.recurrence.frequency.name,
      weekdays: weekdays,
      daysOfMonth: daysOfMonth,
      active: task.active,
      createdAt: task.createdAt,
      updatedAt: task.updatedAt,
    );
  }
}
