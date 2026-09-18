import 'package:flutter/material.dart';

/// App palette — "Focused Calm" direction:
/// - Warm cream surfaces (not stark white) — feels personal, not corporate
/// - Refined mint primary that matches the Routino logo glyph
/// - Deep slate text with plenty of contrast
/// - Warm amber accent for gentle emphasis (used sparingly)
///
/// Every color is a top-level `const` so it can be referenced by name
/// throughout — consistent with the reference architecture.

// ---- Brand ----------------------------------------------------------------

const Color primaryColor = Color(0xFF10B981);
const Color primaryDark = Color(0xFF059669);
const Color primaryContainer = Color(0xFFDFF6EE);
const Color primarySoft = Color(0xFFECFDF5);

const Color accentColor = Color(0xFFF59E0B);
const Color accentSoft = Color(0xFFFEF3C7);

// ---- Surfaces -------------------------------------------------------------

/// Warm cream background — not the default cool grey. Reads as premium.
const Color scaffoldBackground = Color(0xFFF7F5F0);
const Color surfaceColor = Color(0xFFFDFBF7);
const Color cardColor = Colors.white;

// ---- Text -----------------------------------------------------------------

const Color textPrimary = Color(0xFF0B1220);
const Color textSecondary = Color(0xFF52606D);
const Color textMuted = Color(0xFF9AA5B1);
const Color textOnPrimary = Colors.white;

// ---- Structural -----------------------------------------------------------

const Color borderColor = Color(0xFFECE7DD);
const Color dividerColor = Color(0xFFF1EDE4);
const Color subtleFill = Color(0xFFF5F1E9);

// ---- Semantic -------------------------------------------------------------

const Color successColor = Color(0xFF10B981);
const Color warningColor = Color(0xFFF59E0B);
const Color errorColor = Color(0xFFEF4444);
const Color infoColor = Color(0xFF0EA5E9);

// ---- Frequency chips ------------------------------------------------------

const Color frequencyOnceColor = Color(0xFF8B5CF6);
const Color frequencyDailyColor = Color(0xFF0EA5E9);
const Color frequencyWeeklyColor = Color(0xFFF59E0B);
const Color frequencyMonthlyColor = Color(0xFFEF4444);

// ---- Elevation ------------------------------------------------------------

/// Soft, single-layer shadow. Used everywhere we want lift without noise.
const List<BoxShadow> shadowSm = [
  BoxShadow(
    color: Color(0x0A0B1220),
    blurRadius: 12,
    offset: Offset(0, 4),
  ),
];

/// Slightly stronger for FABs, modal sheets, elevated dialogs.
const List<BoxShadow> shadowMd = [
  BoxShadow(
    color: Color(0x140B1220),
    blurRadius: 24,
    offset: Offset(0, 8),
  ),
];
