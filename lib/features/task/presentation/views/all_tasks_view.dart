import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/routes/app_routes.dart';
import '../../../../core/presentation/widgets/app_snackbar.dart';
import '../../../../core/presentation/widgets/empty_state.dart';
import '../../../category/shared/providers.dart';
import '../../shared/providers.dart';
import '../notifier/task_actions_notifier.dart';
import '../widgets/filter_bar.dart';
import '../widgets/task_card.dart';
import '../widgets/task_list_skeleton.dart';

/// Power view: every occurrence of every task the user has, from each
/// task's anchor up to end-of-today. A daily task gets one card per day
/// it has fired, with its own completion state. Filters (frequency,
/// category, date range, completion status) all evaluate per-occurrence.
///
/// Sort order: uncompleted first (soonest-due ascending), then completed
/// (most-recent first) — so today's uncompleted work sits at the top and
/// the most recent completions sit just below.
class AllTasksView extends ConsumerWidget {
  const AllTasksView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final occurrences = ref.watch(filteredOccurrencesProvider);
    final allTasks = ref.watch(tasksStreamProvider);
    final categories =
        ref.watch(categoriesStreamProvider).value ?? const [];
    final filter = ref.watch(taskFilterProvider);

    final sorted = List.of(occurrences)
      ..sort((a, b) {
        if (a.completed != b.completed) return a.completed ? 1 : -1;
        // Uncompleted: soonest-due first. Completed: most-recent first.
        return a.completed
            ? b.scheduledAt.compareTo(a.scheduledAt)
            : a.scheduledAt.compareTo(b.scheduledAt);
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
                      final occ = sorted[index];
                      final task = occ.task;
                      final category = categories
                          .where((c) => c.id == task.categoryId)
                          .firstOrNull;
                      return TaskCard(
                        key: ValueKey(occ.id),
                        task: task,
                        category: category,
                        completed: occ.completed,
                        scheduledAt: occ.scheduledAt,
                        showDate: true,
                        onToggleCompleted: () async {
                          final result = await ref
                              .read(taskActionsProvider)
                              .toggleCompletion(
                                taskId: task.id,
                                scheduledAt: occ.scheduledAt,
                                completed: !occ.completed,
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
}
