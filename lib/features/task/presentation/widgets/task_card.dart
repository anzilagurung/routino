import 'package:flutter/material.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../category/domain/entity/category.dart';
import '../../domain/entity/task.dart';
import 'frequency_chip.dart';

/// Modern task card:
/// - Category color as a soft left accent stripe + tinted icon puck
/// - Larger radii, single soft shadow (no borders)
/// - Cleaner metadata row using dot separators
/// - Big tappable checkbox with spring feel
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.category,
    required this.completed,
    required this.scheduledAt,
    required this.onToggleCompleted,
    required this.onTap,
    this.showDate = true,
  });

  final Task task;
  final Category? category;
  final bool completed;
  final DateTime scheduledAt;
  final VoidCallback onToggleCompleted;
  final VoidCallback onTap;

  /// When false, the date chip is hidden — useful on Home where every card
  /// is today's occurrence and repeating the date is noise.
  final bool showDate;

  Color get _catColor =>
      category == null ? textMuted : Color(category!.colorValue);

  IconData get _catIcon => category == null
      ? Icons.category_outlined
      : IconData(category!.iconCodePoint, fontFamily: 'MaterialIcons');

  @override
  Widget build(BuildContext context) {
    final isOverdue = !completed && scheduledAt.isBefore(DateTime.now());

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          boxShadow: shadowSm,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Category accent stripe.
                Container(
                  width: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: _catColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _CategoryPuck(color: _catColor, icon: _catIcon),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                task.title,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      decoration: completed
                                          ? TextDecoration.lineThrough
                                          : null,
                                      decorationThickness: 2,
                                      color: completed
                                          ? textMuted
                                          : textPrimary,
                                    ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _CompletionCheckbox(
                              completed: completed,
                              onChanged: onToggleCompleted,
                              color: _catColor,
                            ),
                          ],
                        ),
                        if (task.description.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.only(left: 46),
                            child: Text(
                              task.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: textSecondary,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.only(left: 46),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Line 1 — the "when" info. Date shows only
                              // on views that mix multiple dates (All Tasks);
                              // Home hides it since every card is today.
                              Wrap(
                                spacing: 10,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (showDate)
                                    _MetaChip(
                                      icon: Icons.event_outlined,
                                      text: DateFormatter.formatAdWithBs(
                                        scheduledAt,
                                      ),
                                    ),
                                  _MetaChip(
                                    icon: Icons.schedule,
                                    text: DateFormatter.formatTimeOfDay(
                                      task.time.hour,
                                      task.time.minute,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              // Line 2 — classification chips.
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  _MetaChip(
                                    icon: _catIcon,
                                    text: category?.name ?? 'Uncategorized',
                                    color: _catColor,
                                  ),
                                  FrequencyChip(
                                    frequency: task.recurrence.frequency,
                                  ),
                                  if (isOverdue) const _OverdueChip(),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryPuck extends StatelessWidget {
  const _CategoryPuck({required this.color, required this.icon});

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 18, color: color),
    );
  }
}

class _CompletionCheckbox extends StatelessWidget {
  const _CompletionCheckbox({
    required this.completed,
    required this.onChanged,
    required this.color,
  });

  final bool completed;
  final VoidCallback onChanged;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onChanged,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: completed ? color : Colors.transparent,
          border: Border.all(
            color: completed ? color : borderColor,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(999),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (child, anim) =>
              ScaleTransition(scale: anim, child: child),
          child: completed
              ? const Icon(
                  Icons.check_rounded,
                  key: ValueKey('check'),
                  color: Colors.white,
                  size: 18,
                )
              : const SizedBox(key: ValueKey('empty')),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: c),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 12,
            color: c,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _OverdueChip extends StatelessWidget {
  const _OverdueChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: warningColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 12, color: warningColor),
          SizedBox(width: 3),
          Text(
            'Overdue',
            style: TextStyle(
              color: warningColor,
              fontWeight: FontWeight.w700,
              fontSize: 11,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
