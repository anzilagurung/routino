import 'package:flutter/material.dart' hide DateTimeRange;
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../category/shared/providers.dart';
import '../../domain/entity/completion_status.dart';
import '../../domain/entity/frequency.dart';
import '../../domain/entity/task_filter.dart';
import '../../shared/providers.dart';

/// Which filters to expose in the pill row.
///
/// - `today` — Home. Only Frequency + Category (date is implicit).
/// - `all` — All Tasks. Every axis: Frequency, Category, Date, Range,
///   Completion status.
enum FilterBarMode { today, all }

class FilterBar extends ConsumerWidget {
  const FilterBar({super.key, this.mode = FilterBarMode.today});

  final FilterBarMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(taskFilterProvider);
    final categories =
        ref.watch(categoriesStreamProvider).value ?? const [];

    final showDates = mode == FilterBarMode.all;
    final showCompletion = mode == FilterBarMode.all;

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          if (!filter.isEmpty) ...[
            _Chip(
              icon: Icons.close_rounded,
              label: 'Clear',
              active: true,
              onTap: () =>
                  ref.read(taskFilterProvider.notifier).state = TaskFilter.empty,
            ),
            const SizedBox(width: 8),
          ],
          _Chip(
            icon: Icons.repeat_rounded,
            label: filter.frequency == null
                ? 'Frequency'
                : filter.frequency!.label,
            active: filter.frequency != null,
            onTap: () => _pickFrequency(context, ref, filter),
          ),
          const SizedBox(width: 8),
          _Chip(
            icon: Icons.folder_outlined,
            label: filter.categoryId == null
                ? 'Category'
                : (categories
                        .where((c) => c.id == filter.categoryId)
                        .firstOrNull
                        ?.name ??
                    'Category'),
            active: filter.categoryId != null,
            onTap: () => _pickCategory(context, ref, filter),
          ),
          if (showCompletion) ...[
            const SizedBox(width: 8),
            _Chip(
              icon: Icons.check_circle_outline,
              label: filter.completionStatus == CompletionStatus.all
                  ? 'Status'
                  : filter.completionStatus.label,
              active: filter.completionStatus != CompletionStatus.all,
              onTap: () => _pickCompletion(context, ref, filter),
            ),
          ],
          if (showDates) ...[
            const SizedBox(width: 8),
            // Only a Range picker — a single day is expressible as a
            // start==end range, and having both "Date" and "Range" chips
            // was redundant.
            _Chip(
              icon: Icons.date_range_outlined,
              label: filter.range == null
                  ? 'Date'
                  : _rangeLabel(filter.range!),
              active: filter.range != null,
              onTap: () => _pickRange(context, ref, filter),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickFrequency(
    BuildContext context,
    WidgetRef ref,
    TaskFilter filter,
  ) async {
    final result = await showModalBottomSheet<Frequency?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 12, 24, 8),
              child: Text(
                'Filter by frequency',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
            ),
            for (final f in Frequency.values)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text(f.label),
                trailing: filter.frequency == f
                    ? const Icon(Icons.check, color: primaryColor)
                    : null,
                onTap: () => Navigator.of(ctx).pop(f),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (result == null) return;
    ref.read(taskFilterProvider.notifier).state =
        filter.copyWith(frequency: result);
  }

  Future<void> _pickCategory(
    BuildContext context,
    WidgetRef ref,
    TaskFilter filter,
  ) async {
    final categories =
        ref.read(categoriesStreamProvider).value ?? const [];
    if (categories.isEmpty) return;
    final result = await showModalBottomSheet<String?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 12, 24, 8),
              child: Text(
                'Filter by category',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
            ),
            for (final cat in categories)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Color(cat.colorValue).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    IconData(cat.iconCodePoint, fontFamily: 'MaterialIcons'),
                    color: Color(cat.colorValue),
                    size: 18,
                  ),
                ),
                title: Text(cat.name),
                trailing: filter.categoryId == cat.id
                    ? const Icon(Icons.check, color: primaryColor)
                    : null,
                onTap: () => Navigator.of(ctx).pop(cat.id),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (result == null) return;
    ref.read(taskFilterProvider.notifier).state =
        filter.copyWith(categoryId: result);
  }

  Future<void> _pickCompletion(
    BuildContext context,
    WidgetRef ref,
    TaskFilter filter,
  ) async {
    final result = await showModalBottomSheet<CompletionStatus?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 12, 24, 8),
              child: Text(
                'Filter by status',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
            ),
            for (final s in CompletionStatus.values)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text(s.label),
                trailing: filter.completionStatus == s
                    ? const Icon(Icons.check, color: primaryColor)
                    : null,
                onTap: () => Navigator.of(ctx).pop(s),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (result == null) return;
    ref.read(taskFilterProvider.notifier).state =
        filter.copyWith(completionStatus: result);
  }

  Future<void> _pickRange(
    BuildContext context,
    WidgetRef ref,
    TaskFilter filter,
  ) async {
    final now = DateTime.now();
    final result = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (result == null) return;
    ref.read(taskFilterProvider.notifier).state = filter.copyWith(
      range: DateTimeRange(start: result.start, end: result.end),
    );
  }

  /// Compact label for the Date chip. A same-day pick reads as just the
  /// date; a real range shows both endpoints with an arrow separator.
  String _rangeLabel(DateTimeRange range) {
    final start = DateFormatter.formatAd(range.start);
    final end = DateFormatter.formatAd(range.end);
    if (start == end) return start;
    return '$start → $end';
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: active ? textPrimary : cardColor,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? textPrimary : borderColor,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: active ? Colors.white : textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
