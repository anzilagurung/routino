import 'package:flutter/material.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../domain/entity/frequency.dart';

/// Small colored chip shown on task cards + details header.
class FrequencyChip extends StatelessWidget {
  const FrequencyChip({super.key, required this.frequency});

  final Frequency frequency;

  Color get _color {
    switch (frequency) {
      case Frequency.once:
        return frequencyOnceColor;
      case Frequency.daily:
        return frequencyDailyColor;
      case Frequency.weekly:
        return frequencyWeeklyColor;
      case Frequency.monthly:
        return frequencyMonthlyColor;
    }
  }

  IconData get _icon {
    switch (frequency) {
      case Frequency.once:
        return Icons.event_available_outlined;
      case Frequency.daily:
        return Icons.today_outlined;
      case Frequency.weekly:
        return Icons.calendar_view_week_outlined;
      case Frequency.monthly:
        return Icons.calendar_month_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: 12, color: _color),
          const SizedBox(width: 4),
          Text(
            frequency.label,
            style: TextStyle(
              color: _color,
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
