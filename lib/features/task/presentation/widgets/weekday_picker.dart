import 'package:flutter/material.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/utils/date_formatter.dart';

class WeekdayPicker extends StatelessWidget {
  const WeekdayPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int weekday = DateTime.monday;
            weekday <= DateTime.sunday;
            weekday++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: weekday == DateTime.sunday ? 0 : 6,
              ),
              child: _Chip(
                label: DateFormatter.shortWeekday(weekday).substring(0, 1),
                fullLabel: DateFormatter.shortWeekday(weekday),
                selected: selected.contains(weekday),
                onTap: () {
                  final next = Set<int>.from(selected);
                  if (next.contains(weekday)) {
                    next.remove(weekday);
                  } else {
                    next.add(weekday);
                  }
                  onChanged(next);
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.fullLabel,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String fullLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? primaryColor : cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? primaryColor : borderColor,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: primaryColor.withValues(alpha: 0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}
