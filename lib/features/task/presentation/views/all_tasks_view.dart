import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/routes/app_routes.dart';
import '../../../../core/presentation/widgets/app_snackbar.dart';
import '../../../../core/presentation/widgets/empty_state.dart';
import '../../../category/shared/providers.dart';
import '../../domain/entity/task.dart';
import '../../shared/providers.dart';
import '../notifier/task_actions_notifier.dart';
import '../widgets/filter_bar.dart';
import '../widgets/task_card.dart';
import '../widgets/task_list_skeleton.dart';

/// Power view: every task the user has, with all filter axes available
/// (frequency, category, date, date range, completion status).
///
/// Sort order: uncompleted first, then completed. Within each group, sort
/// by next-upcoming occurrence datetime ascending — so the very next thing
/// on the user's plate is always at the top.
class AllTasksView extends ConsumerWidget {
  const AllTasksView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(filteredTasksProvider);
    final allTasks = ref.watch(tasksStreamProvider);
    final categories =
        ref.watch(categoriesStreamProvider).value ?? const [];
    final completions =
        ref.watch(completionsStreamProvider).value ?? const [];
    final filter = ref.watch(taskFilterProvider);

    // Every card shows the task's ANCHOR date/time — the date the user
    // picked when creating the task, same value Task Details shows. Filter
    // matches on anchor too, so filter chip, card date, and details view
    // are always consistent. (An earlier version resolved a per-context
    // "next occurrence" here, which caused the card date to drift away
    // from the date the user set.)
    bool isDone(Task t) => completions
        .any((c) => c.id == _occurrenceKey(t.id, t.anchorDateTime));

    final sorted = List<Task>.from(tasks)
      ..sort((a, b) {
        final aDone = isDone(a);
        final bDone = isDone(b);
        if (aDone != bDone) return aDone ? 1 : -1;
        return a.anchorDateTime.compareTo(b.anchorDateTime);
      });

    return Scaffold(
      backgroundColor: scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('All tasks'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),
            const FilterBar(mode: FilterBarMode.all),
            const SizedBox(height: 12),
            Expanded(
              child: allTasks.when(
                loading: () => const TaskListSkeleton(
                  padding: EdgeInsets.fromLTRB(20, 4, 20, 32),
                ),
                error: (err, _) => Center(child: Text(err.toString())),
                data: (_) {
                  if (sorted.isEmpty) {
                    return EmptyState(
                      icon: Icons.search_off_outlined,
                      title: filter.isEmpty
                          ? 'No tasks yet'
                          : 'No matching tasks',
                      message: filter.isEmpty
                          ? 'Add your first task from the Home screen.'
                          : 'Try adjusting or clearing your filters.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                    itemCount: sorted.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final task = sorted[index];
                      final category = categories
                          .where((c) => c.id == task.categoryId)
                          .firstOrNull;
                      final scheduledAt = task.anchorDateTime;
                      final occurrenceKey =
                          _occurrenceKey(task.id, scheduledAt);
                      final completed =
                          completions.any((c) => c.id == occurrenceKey);
                      return TaskCard(
                        task: task,
                        category: category,
                        completed: completed,
                        scheduledAt: scheduledAt,
                        showDate: true,
                        onToggleCompleted: () async {
                          final result = await ref
                              .read(taskActionsProvider)
                              .toggleCompletion(
                                taskId: task.id,
                                scheduledAt: scheduledAt,
                                completed: !completed,
                              );
                          if (!context.mounted) return;
                          result.fold(
                            (err) => AppSnackbar.showError(
                              context,
                              err.displayMessage,
                            ),
                            (_) {},
                          );
                        },
                        onTap: () => Navigator.of(context).pushNamed(
                          AppRoutes.taskDetails,
                          arguments: task.id,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _occurrenceKey(String taskId, DateTime scheduledAt) {
    String pad(int v, [int w = 2]) => v.toString().padLeft(w, '0');
    return '$taskId#${pad(scheduledAt.year, 4)}${pad(scheduledAt.month)}'
        '${pad(scheduledAt.day)}${pad(scheduledAt.hour)}'
        '${pad(scheduledAt.minute)}';
  }
}
