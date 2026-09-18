import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/shared/providers.dart';
import '../data/data_source/task_remote_data_source.dart';
import '../data/repository/task_repository_impl.dart';
import '../domain/entity/task.dart';
import '../domain/entity/task_completion.dart';
import '../domain/entity/task_filter.dart';
import '../domain/entity/task_occurrence.dart';
import '../domain/repository/task_repository.dart';
import '../domain/service/recurrence_calculator.dart';
import '../domain/service/recurrence_describer.dart';
import '../domain/service/reminder_calculator.dart';
import '../domain/service/task_filter_service.dart';

// ---- services (stateless) --------------------------------------------------

final recurrenceCalculatorProvider =
    Provider<RecurrenceCalculator>((ref) => const RecurrenceCalculator());

final reminderCalculatorProvider =
    Provider<ReminderCalculator>((ref) => const ReminderCalculator());

final taskFilterServiceProvider =
    Provider<TaskFilterService>((ref) => const TaskFilterService());

final recurrenceDescriberProvider =
    Provider<RecurrenceDescriber>((ref) => const RecurrenceDescriber());

// ---- data / repository -----------------------------------------------------

final taskRemoteDataSourceProvider = Provider<TaskRemoteDataSource?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  return TaskRemoteDataSource(
    firestore: ref.watch(firestoreProvider),
    userId: userId,
  );
});

final taskRepositoryProvider = Provider<TaskRepository?>((ref) {
  final remote = ref.watch(taskRemoteDataSourceProvider);
  if (remote == null) return null;
  return TaskRepositoryImpl(remote);
});

// ---- live streams ----------------------------------------------------------

final tasksStreamProvider = StreamProvider<List<Task>>((ref) {
  final repo = ref.watch(taskRepositoryProvider);
  if (repo == null) return Stream.value(const []);
  return repo.watchTasks();
});

final completionsStreamProvider = StreamProvider<List<TaskCompletion>>((ref) {
  final repo = ref.watch(taskRepositoryProvider);
  if (repo == null) return Stream.value(const []);
  return repo.watchCompletions();
});

// ---- current active filter (session-scoped) --------------------------------

final taskFilterProvider =
    StateProvider<TaskFilter>((ref) => TaskFilter.empty);

/// Filtered tasks — recomputed whenever tasks, completions, or the filter
/// change. Completions are passed in so the completion-status filter axis
/// can be applied without the caller re-implementing it.
final filteredTasksProvider = Provider<List<Task>>((ref) {
  final tasks = ref.watch(tasksStreamProvider).value ?? const <Task>[];
  final filter = ref.watch(taskFilterProvider);
  final completions =
      ref.watch(completionsStreamProvider).value ?? const [];
  final service = ref.watch(taskFilterServiceProvider);
  return service.apply(tasks, filter, completions: completions);
});

/// Occurrences for a specific date. Useful for the "today" screen.
final occurrencesForDateProvider =
    Provider.family<List<TaskOccurrence>, DateTime>((ref, date) {
  final tasks = ref.watch(tasksStreamProvider).value ?? const <Task>[];
  final calc = ref.watch(recurrenceCalculatorProvider);
  final completions =
      ref.watch(completionsStreamProvider).value ?? const [];

  final start = DateTime(date.year, date.month, date.day);
  final end = start.add(const Duration(days: 1));

  final results = <TaskOccurrence>[];
  for (final task in tasks) {
    final upcoming = calc.nextOccurrences(task, from: start, count: 8);
    for (final dt in upcoming) {
      if (dt.isBefore(end)) {
        final occ = TaskOccurrence(task: task, scheduledAt: dt);
        final completed =
            completions.any((c) => c.id == occ.id);
        results.add(TaskOccurrence(
          task: task,
          scheduledAt: dt,
          completed: completed,
        ));
      }
    }
  }
  results.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  return results;
});
