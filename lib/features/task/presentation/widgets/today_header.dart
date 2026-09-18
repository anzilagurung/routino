import 'package:flutter/material.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';

/// Compact date pill shown above Home's task list. Since Home is now
/// today-only, every task shares this date — display it once here and let
/// the individual cards drop their date chip.
class TodayHeader extends StatelessWidget {
  const TodayHeader({super.key, DateTime? date}) : _date = date;

  final DateTime? _date;

  @override
  Widget build(BuildContext context) {
    final date = _date ?? DateTime.now();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.today_outlined, size: 14, color: primaryDark),
          const SizedBox(width: 6),
          Text(
            DateFormatter.formatAd(date),
            style: const TextStyle(
              color: textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 3,
            height: 3,
            decoration: const BoxDecoration(
              color: textMuted,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            DateFormatter.formatBs(date),
            style: const TextStyle(
              color: textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
