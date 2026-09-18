import 'package:flutter/material.dart';
import 'package:nepali_date_picker/nepali_date_picker.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';

/// Inline dual-calendar date pill.
///
/// Visual language matches the Home screen's `TodayHeader` — single row,
/// AD on the left, dot separator, BS on the right, with a tinted calendar
/// icon puck on the far left. Both halves are independent tap targets:
/// tapping the AD text opens the Gregorian picker, tapping the BS text
/// opens the Nepali BS picker. The canonical stored value is always
/// Gregorian `DateTime`; BS is derived on read.
class BsAdDatePickerField extends StatelessWidget {
  const BsAdDatePickerField({
    super.key,
    required this.date,
    required this.onChanged,
  });

  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pickAd(BuildContext context) async {
    final now = DateTime.now();
    final result = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (result == null) return;
    onChanged(DateTime(result.year, result.month, result.day));
  }

  Future<void> _pickBs(BuildContext context) async {
    final result = await showNepaliDatePicker(
      context: context,
      initialDate: date.toNepaliDateTime(),
      firstDate: NepaliDateTime(2070),
      lastDate: NepaliDateTime(2100),
      initialDatePickerMode: DatePickerMode.day,
    );
    if (result == null) return;
    final ad = result.toDateTime();
    onChanged(DateTime(ad.year, ad.month, ad.day));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: borderColor),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.event_outlined,
              size: 20,
              color: primaryDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Date',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _DateHalf(
                      label: DateFormatter.formatAd(date),
                      onTap: () => _pickAd(context),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Container(
                        width: 4,
                        height: 4,
                        decoration: const BoxDecoration(
                          color: textMuted,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    _DateHalf(
                      label: DateFormatter.formatBs(date),
                      onTap: () => _pickBs(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One side of the AD · BS pill. Independently tappable so users can
/// pick with whichever calendar they think in. Both halves share identical
/// styling — Nepali vs Gregorian month names already make the calendar
/// unambiguous, no visual hierarchy needed.
class _DateHalf extends StatelessWidget {
  const _DateHalf({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Text(
            label,
            style: const TextStyle(
              color: textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }
}
