import 'package:flutter/material.dart';

import '../resources/colors.dart';
import '../theme/app_theme.dart';

/// Uniform snackbars — dark pill, colored dot accent, rounded corners.
/// Non-jarring: even error uses a subtle red dot, not a scary red bar.
class AppSnackbar {
  const AppSnackbar._();

  static void showSuccess(BuildContext context, String message) =>
      _show(context, message, successColor, Icons.check_circle);

  static void showError(BuildContext context, String message) =>
      _show(context, message, errorColor, Icons.error);

  static void showInfo(BuildContext context, String message) =>
      _show(context, message, infoColor, Icons.info);

  static void _show(
    BuildContext context,
    String message,
    Color accent,
    IconData icon,
  ) {
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: textPrimary,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          elevation: 8,
          duration: const Duration(seconds: 3),
        ),
      );
  }
}
