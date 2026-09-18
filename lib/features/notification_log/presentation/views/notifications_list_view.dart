import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/routes/app_routes.dart';
import '../../../../core/presentation/widgets/app_snackbar.dart';
import '../../../../core/presentation/widgets/empty_state.dart';
import '../../../../core/presentation/widgets/section_header.dart';
import '../../domain/entity/notification_log_entry.dart';
import '../../shared/providers.dart';
import '../widgets/notification_log_item.dart';

class NotificationsListView extends ConsumerWidget {
  const NotificationsListView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notificationLogStreamProvider);

    return Scaffold(
      backgroundColor: scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Clear all',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () => _confirmClear(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text(err.toString())),
        data: (entries) {
          if (entries.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none_outlined,
              title: 'No notifications yet',
              message: 'Reminders you receive will show up here.',
            );
          }

          final delivered = entries.where((e) => e.isDelivered).toList();
          final upcoming = entries.where((e) => e.isUpcoming).toList()
            ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              if (upcoming.isNotEmpty) ...[
                SectionHeader(label: 'Upcoming (${upcoming.length})'),
                const SizedBox(height: 10),
                for (final e in upcoming) ...[
                  NotificationLogItem(
                    entry: e,
                    onTap: () => _openTaskIfLinked(context, e),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 16),
              ],
              if (delivered.isNotEmpty) ...[
                SectionHeader(label: 'Delivered (${delivered.length})'),
                const SizedBox(height: 10),
                for (final e in delivered) ...[
                  NotificationLogItem(
                    entry: e,
                    onTap: () => _openTaskIfLinked(context, e),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  void _openTaskIfLinked(BuildContext context, NotificationLogEntry entry) {
    if (entry.taskId == null) return;
    Navigator.of(context).pushNamed(
      AppRoutes.taskDetails,
      arguments: entry.taskId,
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear all notifications?'),
        content: const Text(
          'Removes every delivered and upcoming entry from your '
          'notifications history. Reminders themselves are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: errorColor),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final repo = ref.read(notificationLogRepositoryProvider);
    if (repo == null) return;
    final result = await repo.clearAll();
    if (!context.mounted) return;
    result.fold(
      (err) => AppSnackbar.showError(context, err.displayMessage),
      (_) => AppSnackbar.showSuccess(context, 'Cleared'),
    );
  }
}
