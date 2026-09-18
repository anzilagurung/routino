import 'package:flutter/material.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../domain/entity/notification_log_entry.dart';
import '../../domain/entity/notification_source.dart';

class NotificationLogItem extends StatelessWidget {
  const NotificationLogItem({super.key, required this.entry, this.onTap});

  final NotificationLogEntry entry;
  final VoidCallback? onTap;

  Color get _sourceColor {
    switch (entry.source) {
      case NotificationSource.reminder:
        return primaryColor;
      case NotificationSource.lateFollowup:
        return warningColor;
      case NotificationSource.fcm:
        return infoColor;
    }
  }

  IconData get _sourceIcon {
    switch (entry.source) {
      case NotificationSource.reminder:
        return Icons.notifications_active_outlined;
      case NotificationSource.lateFollowup:
        return Icons.schedule;
      case NotificationSource.fcm:
        return Icons.cloud_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = entry.isUpcoming;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            boxShadow: shadowSm,
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _sourceColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_sourceIcon, color: _sourceColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        _SourceTag(
                          label: upcoming ? 'Upcoming' : entry.source.label,
                          color: upcoming ? textMuted : _sourceColor,
                        ),
                      ],
                    ),
                    if (entry.body.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        entry.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: textSecondary,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      DateFormatter.formatDateTime(entry.scheduledAt),
                      style: const TextStyle(
                        color: textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceTag extends StatelessWidget {
  const _SourceTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
