import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entity/frequency.dart';
import '../../domain/entity/recurrence.dart';
import '../../domain/entity/task.dart';
import '../../domain/entity/task_params.dart';
import '../../domain/entity/time_of_day_value.dart';
import 'task_actions_notifier.dart';

part 'task_form_notifier.freezed.dart';

/// Form state for Add/Edit task. Uses a freezed union of statuses so the UI
/// can react to submitting / success / failure without inspecting bools.
@freezed
abstract class TaskFormState with _$TaskFormState {
  const factory TaskFormState({
    String? editingTaskId,
    @Default('') String title,
    @Default('') String description,
    String? categoryId,
    DateTime? date,
    @Default(TimeOfDayValue(hour: 8, minute: 0)) TimeOfDayValue time,
    @Default(Frequency.once) Frequency frequency,
    @Default(<int>{}) Set<int> weekdays,
    @Default(<int>{}) Set<int> daysOfMonth,
    @Default(false) bool submitting,
    @Default(false) bool saved,
    AppException? error,
  }) = _TaskFormState;

  const TaskFormState._();

  Recurrence toRecurrence() {
    switch (frequency) {
      case Frequency.once:
        return const Recurrence.once();
      case Frequency.daily:
        return const Recurrence.daily();
      case Frequency.weekly:
        return Recurrence.weekly(weekdays: weekdays);
      case Frequency.monthly:
        return Recurrence.monthly(daysOfMonth: daysOfMonth);
    }
  }

  bool get isValid {
    if (title.trim().isEmpty) return false;
    if (categoryId == null) return false;
    if (date == null) return false;
    if (frequency == Frequency.weekly && weekdays.isEmpty) return false;
    if (frequency == Frequency.monthly && daysOfMonth.isEmpty) return false;
    return true;
  }
}

class TaskFormNotifier extends Notifier<TaskFormState> {
  @override
  TaskFormState build() {
    final now = DateTime.now();
    return TaskFormState(
      date: now,
      time: TimeOfDayValue.fromDateTime(now),
    );
  }

  void hydrateFrom(Task task) {
    state = TaskFormState(
      editingTaskId: task.id,
      title: task.title,
      description: task.description,
      categoryId: task.categoryId,
      date: task.anchorDate,
      time: task.time,
      frequency: task.recurrence.frequency,
      weekdays: task.recurrence.maybeWhen(
        weekly: (w) => w,
        orElse: () => const <int>{},
      ),
      daysOfMonth: task.recurrence.maybeWhen(
        monthly: (d) => d,
        orElse: () => const <int>{},
      ),
    );
  }

  void setTitle(String v) => state = state.copyWith(title: v);
  void setDescription(String v) => state = state.copyWith(description: v);
  void setCategory(String id) => state = state.copyWith(categoryId: id);
  void setDate(DateTime v) => state = state.copyWith(date: v);
  void setTime(TimeOfDayValue v) => state = state.copyWith(time: v);

  void setFrequency(Frequency v) {
    // Clear the fields that don't apply.
    state = state.copyWith(
      frequency: v,
      weekdays:
          v == Frequency.weekly ? state.weekdays : const <int>{},
      daysOfMonth:
          v == Frequency.monthly ? state.daysOfMonth : const <int>{},
    );
  }

  void setWeekdays(Set<int> v) => state = state.copyWith(weekdays: v);
  void setDaysOfMonth(Set<int> v) => state = state.copyWith(daysOfMonth: v);

  Future<void> submit() async {
    if (!state.isValid) return;
    state = state.copyWith(submitting: true, error: null);
    final actions = ref.read(taskActionsProvider);

    final result = state.editingTaskId == null
        ? await actions.create(
            CreateTaskParams(
              title: state.title,
              description: state.description,
              categoryId: state.categoryId!,
              anchorDate: state.date!,
              time: state.time,
              recurrence: state.toRecurrence(),
            ),
          )
        : await actions.update(
            UpdateTaskParams(
              id: state.editingTaskId!,
              title: state.title,
              description: state.description,
              categoryId: state.categoryId!,
              anchorDate: state.date!,
              time: state.time,
              recurrence: state.toRecurrence(),
            ),
          );

    result.fold(
      (err) => state = state.copyWith(submitting: false, error: err),
      (_) => state = state.copyWith(submitting: false, saved: true),
    );
  }

  void reset() {
    final now = DateTime.now();
    state = TaskFormState(
      date: now,
      time: TimeOfDayValue.fromDateTime(now),
    );
  }
}

final taskFormNotifierProvider =
    NotifierProvider<TaskFormNotifier, TaskFormState>(TaskFormNotifier.new);
