import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/routes/app_routes.dart';
import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/presentation/widgets/app_snackbar.dart';
import '../../../../core/presentation/widgets/circle_icon_button.dart';
import '../../../../core/presentation/widgets/empty_state.dart';
import '../../../../core/presentation/widgets/greeting_header.dart';
import '../../../auth/shared/providers.dart';
import '../../../category/shared/providers.dart';
import '../../../notification/shared/providers.dart';
import '../../domain/entity/completion_status.dart';
import '../../domain/entity/frequency.dart';
import '../../domain/entity/task_occurrence.dart';
import '../../shared/providers.dart';
import '../notifier/task_actions_notifier.dart';
import '../widgets/filter_bar.dart';
import '../widgets/task_card.dart';
import '../widgets/task_list_skeleton.dart';
import '../widgets/today_header.dart';

/// Home — today only. Every card is a today's-occurrence of some task
/// (one-time whose date is today, or a recurring task that fires today).
/// The date is shown once at the top; cards hide their date chip.
class HomeView extends ConsumerWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(categorySeederProvider);
    ref.watch(notificationPermissionBootstrapProvider);

    final today = DateTime.now();
    final userAsync = ref.watch(authUserStreamProvider);
    final categories =
        ref.watch(categoriesStreamProvider).value ?? const [];
    final filter = ref.watch(taskFilterProvider);

    // First-load detection. The derived providers below collapse "loading"
    // into an empty list, which briefly renders the "Nothing due today"
    // empty state on cold start / hot restart — misleading. We watch the
    // raw streams and swap in a skeleton until BOTH have yielded once.
    final tasksAsync = ref.watch(tasksStreamProvider);
    final completionsAsync = ref.watch(completionsStreamProvider);
    final isFirstLoading =
        !tasksAsync.hasValue || !completionsAsync.hasValue;

    // Every card on Home is a today's occurrence. Uses the existing
    // provider that generates occurrences per task for a given day.
    final occurrences =
        ref.watch(occurrencesForDateProvider(today));
    final filteredOccurrences =
        _applyHomeFilters(occurrences, filter);
    final sorted = _sort(filteredOccurrences);
    final done =
        filteredOccurrences.where((o) => o.completed).length;
    final total = filteredOccurrences.length;
    final userName = _greetingName(userAsync.value?.email);

    return Scaffold(
      backgroundColor: scaffoldBackground,
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add_rounded),
        label: const Text('New task'),
        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.addTask),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              sliver: SliverToBoxAdapter(
                child: GreetingHeader(
                  name: userName,
                  // Suppress the "all clear today" wording while data is
                  // still loading — it reads as a confident "you have
                  // nothing", which is misleading before the first payload
                  // arrives. A dash keeps the layout stable without lying.
                  subtitle: isFirstLoading
                      ? '—'
                      : total == 0
                          ? "You're all clear today."
                          : '$done of $total done today',
                  trailing: Row(
                    children: [
                      CircleIconButton(
                        icon: Icons.notifications_outlined,
                        tooltip: 'Notifications',
                        onTap: () => Navigator.of(context)
                            .pushNamed(AppRoutes.notifications),
                      ),
                      const SizedBox(width: 8),
                      CircleIconButton(
                        icon: Icons.tune_rounded,
                        tooltip: 'Settings',
                        onTap: () => Navigator.of(context)
                            .pushNamed(AppRoutes.settings),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (!isFirstLoading && total > 0)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                sliver: SliverToBoxAdapter(
                  child: _TodayProgressCard(done: done, total: total),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Row(
                  children: [
                    Text(
                      "Today's routine",
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: textPrimary),
                    ),
                    const SizedBox(width: 8),
                    // Hide the count pill during first load — otherwise it
                    // flashes "0" before real data arrives.
                    if (!isFirstLoading)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: subtleFill,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$total',
                          style: const TextStyle(
                            color: textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    const Spacer(),
                    _ViewAllButton(),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TodayHeader(date: today),
                ),
              ),
            ),
            const SliverToBoxAdapter(
              child: FilterBar(mode: FilterBarMode.today),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            if (isFirstLoading)
              const SliverToBoxAdapter(child: TaskListSkeleton())
            else
              _buildListSliver(context, ref, sorted, categories, filter),
          ],
        ),
      ),
    );
  }

  Widget _buildListSliver(
    BuildContext context,
    WidgetRef ref,
    List<TaskOccurrence> sorted,
    List categories,
    dynamic filter,
  ) {
    if (sorted.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: Icons.event_available_outlined,
          title: filter.isEmpty
              ? 'Nothing due today'
              : 'No matching tasks today',
          message: filter.isEmpty
              ? 'Add a task or tap View all to see everything.'
              : 'Try adjusting or clearing your filters.',
          action: filter.isEmpty
              ? ElevatedButton.icon(
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add your first task'),
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.addTask),
                )
              : null,
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
      sliver: SliverList.separated(
        itemCount: sorted.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final occ = sorted[index];
          final task = occ.task;
          final category = categories
              .where((c) => c.id == task.categoryId)
              .firstOrNull;
          return TaskCard(
            task: task,
            category: category,
            completed: occ.completed,
            scheduledAt: occ.scheduledAt,
            showDate: false,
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
                (err) => AppSnackbar.showError(context, err.displayMessage),
                (_) {},
              );
            },
            onTap: () => Navigator.of(context).pushNamed(
              AppRoutes.taskDetails,
              arguments: task.id,
            ),
          );
        },
      ),
    );
  }

  /// Apply the two filters Home exposes: frequency + category + completion.
  /// Date and range are ignored on Home (implicitly today).
  List<TaskOccurrence> _applyHomeFilters(
    List<TaskOccurrence> occurrences,
    dynamic filter,
  ) {
    return occurrences.where((o) {
      if (filter.frequency != null &&
          o.task.recurrence.frequency != filter.frequency) {
        return false;
      }
      if (filter.categoryId != null && o.task.categoryId != filter.categoryId) {
        return false;
      }
      if (filter.completionStatus == CompletionStatus.completed &&
          !o.completed) return false;
      if (filter.completionStatus == CompletionStatus.pending && o.completed) {
        return false;
      }
      return true;
    }).toList();
  }

  /// Uncompleted first (by time asc), then completed (by time asc).
  List<TaskOccurrence> _sort(List<TaskOccurrence> occurrences) {
    final copy = List<TaskOccurrence>.from(occurrences);
    copy.sort((a, b) {
      if (a.completed != b.completed) return a.completed ? 1 : -1;
      return a.scheduledAt.compareTo(b.scheduledAt);
    });
    return copy;
  }

  String _greetingName(String? email) {
    if (email == null || email.isEmpty) return 'there';
    final prefix = email.split('@').first;
    if (prefix.isEmpty) return 'there';
    return prefix[0].toUpperCase() + prefix.substring(1);
  }
}

/// Unused parameter kept for signature parity with the older widget.
// ignore: unused_element
Frequency _referenceFrequency() => Frequency.once;

class _ViewAllButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.allTasks),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: primarySoft,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: primaryContainer),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'View all',
                style: TextStyle(
                  color: primaryDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: 4),
              Icon(Icons.arrow_forward_rounded,
                  size: 14, color: primaryDark),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayProgressCard extends StatelessWidget {
  const _TodayProgressCard({required this.done, required this.total});

  final int done;
  final int total;

  double get _progress => total == 0 ? 0 : done / total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryDark, primaryColor],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "TODAY'S ROUTINE",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  done == total
                      ? 'All done — nice work.'
                      : '$done of $total complete',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 6,
                    backgroundColor: Colors.white24,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${(_progress * 100).round()}%',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
