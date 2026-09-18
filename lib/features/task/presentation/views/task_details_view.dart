import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/routes/app_routes.dart';
import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/presentation/widgets/app_snackbar.dart';
import '../../../../core/presentation/widgets/circle_icon_button.dart';
import '../../../../core/presentation/widgets/section_header.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../category/shared/providers.dart';
import '../../shared/providers.dart';
import '../notifier/task_actions_notifier.dart';
import '../widgets/frequency_chip.dart';

class TaskDetailsView extends ConsumerWidget {
  const TaskDetailsView({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksStreamProvider).value ?? const [];
    final task = tasks.where((t) => t.id == taskId).firstOrNull;

    if (task == null) {
      return Scaffold(
        backgroundColor: scaffoldBackground,
        appBar: AppBar(),
        body: const Center(child: Text('Task not found.')),
      );
    }

    final categories =
        ref.watch(categoriesStreamProvider).value ?? const [];
    final category =
        categories.where((c) => c.id == task.categoryId).firstOrNull;
    final describer = ref.watch(recurrenceDescriberProvider);
    final reminderCalc = ref.watch(reminderCalculatorProvider);

    final categoryColor =
        category == null ? textMuted : Color(category.colorValue);
    final categoryIcon = category == null
        ? Icons.category_outlined
        : IconData(category.iconCodePoint, fontFamily: 'MaterialIcons');

    return Scaffold(
      backgroundColor: scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        actions: [
          CircleIconButton(
            icon: Icons.edit_outlined,
            tooltip: 'Edit',
            onTap: () => Navigator.of(context).pushNamed(
              AppRoutes.editTask,
              arguments: task.id,
            ),
          ),
          const SizedBox(width: 8),
          CircleIconButton(
            icon: Icons.delete_outline_rounded,
            tooltip: 'Delete',
            color: errorColor,
            onTap: () => _confirmDelete(context, ref, task.id),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // ---- Hero header ---------------------------------------------
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              boxShadow: shadowSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: categoryColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        categoryIcon,
                        color: categoryColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category?.name ?? 'Uncategorized',
                            style: TextStyle(
                              color: categoryColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FrequencyChip(
                            frequency: task.recurrence.frequency,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  task.title,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(color: textPrimary),
                ),
                if (task.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    task.description,
                    style: const TextStyle(
                      color: textSecondary,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ---- Schedule ------------------------------------------------
          const SectionHeader(label: 'Schedule'),
          const SizedBox(height: 10),
          _InfoBlock(
            children: [
              _InfoRow(
                icon: Icons.event_outlined,
                label: 'Date',
                value: DateFormatter.formatAdAndBs(task.anchorDate),
              ),
              _InfoRow(
                icon: Icons.access_time_rounded,
                label: 'Time',
                value: DateFormatter.formatTimeOfDay(
                  task.time.hour,
                  task.time.minute,
                ),
              ),
              _InfoRow(
                icon: Icons.repeat_rounded,
                label: 'Recurrence',
                value: describer.describe(task.recurrence),
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ---- Reminder ------------------------------------------------
          const SectionHeader(label: 'Reminders'),
          const SizedBox(height: 10),
          _InfoBlock(
            children: [
              _InfoRow(
                icon: Icons.notifications_active_outlined,
                label: 'Pre-reminder',
                value: reminderCalc.humanReadable(task.recurrence.frequency),
              ),
              _InfoRow(
                icon: Icons.schedule,
                label: 'Late follow-up',
                value: '1 hour after if not checked',
                isLast: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    String taskId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this task?'),
        content: const Text(
          'This removes the task and cancels all its future reminders. '
          'Delivered notifications stay in your history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: errorColor),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final result = await ref.read(taskActionsProvider).delete(taskId);
    if (!context.mounted) return;
    result.fold(
      (err) => AppSnackbar.showError(context, err.displayMessage),
      (_) {
        AppSnackbar.showSuccess(context, 'Task deleted');
        Navigator.of(context).pop();
      },
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        boxShadow: shadowSm,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(children: children),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 18, color: textSecondary),
              const SizedBox(width: 12),
              SizedBox(
                width: 100,
                child: Text(
                  label,
                  style: const TextStyle(
                    color: textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    color: textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ),
        if (!isLast) const Divider(height: 1),
      ],
    );
  }
}
