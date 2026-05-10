import 'package:flutter/material.dart';

/// AppDesign — Shared design tokens for the entire app.
///
/// Centralises colors, radii, shadows, spacing, and text styles so every
/// screen follows the same visual language. VISUAL-ONLY — no business logic.
class AppDesign {
  AppDesign._();

  // ── Colors ──────────────────────────────────────────────────────────────
  // ── Colors ──────────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF1A1F26);       // Soft Black / Charcoal
  static const Color primaryLight = Color(0xFF2C313A);
  static const Color primarySoft = Color(0xFFEBECEE);   // Very light gray tint
  static const Color accent = Color(0xFFFFD100);         // VimpTech Gold
  static const Color accentLight = Color(0xFFFFF9E6);   // Light gold tint
  static const Color success = Color(0xFF10B981);        // Modern green
  static const Color successLight = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFF59E0B);        // Amber
  static const Color warningLight = Color(0xFFFFFBEB);
  static const Color error = Color(0xFFEF4444);          // Rose/Red
  static const Color errorLight = Color(0xFFFEF2F2);
  static const Color surface = Color(0xFFF9FAFB);        // Soft white bg
  static const Color surfaceAlt = Color(0xFFF3F4F6);    // Slightly deeper gray
  static const Color cardBg = Colors.white;
  static const Color textPrimary = Color(0xFF111827);    // Darkest charcoal
  static const Color textSecondary = Color(0xFF4B5563);  // Medium gray
  static const Color textTertiary = Color(0xFF9CA3AF);   // Muted gray
  static const Color textMuted = Color(0xFFD1D5DB);
  static const Color divider = Color(0xFFE5E7EB);
  static const Color border = Color(0xFFE5E7EB);

  // ── Radius ──────────────────────────────────────────────────────────────
  static const double radiusXs = 6.0;
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 20.0;
  static const double radiusFull = 100.0;

  // ── Shadows ─────────────────────────────────────────────────────────────
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF1A1F36).withOpacity(0.04),
          blurRadius: 16,
          offset: const Offset(0, 2),
          spreadRadius: 0,
        ),
        BoxShadow(
          color: const Color(0xFF1A1F36).withOpacity(0.02),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get cardShadowElevated => [
        BoxShadow(
          color: const Color(0xFF1A1F36).withOpacity(0.07),
          blurRadius: 24,
          offset: const Offset(0, 4),
          spreadRadius: 0,
        ),
        BoxShadow(
          color: const Color(0xFF1A1F36).withOpacity(0.03),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get cardShadowSubtle => [
        BoxShadow(
          color: const Color(0xFF1A1F36).withOpacity(0.03),
          blurRadius: 8,
          offset: const Offset(0, 1),
        ),
      ];

  // ── Spacing ─────────────────────────────────────────────────────────────
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 32.0;

  // ── Reusable Decorations ────────────────────────────────────────────────

  /// Standard card container decoration (replaces Card widget when needed)
  static BoxDecoration get cardDecoration => BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(radiusLg),
        border: Border.all(color: border.withOpacity(0.5), width: 0.5),
        boxShadow: cardShadow,
      );

  static BoxDecoration get cardDecorationElevated => BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(radiusLg),
        border: Border.all(color: border.withOpacity(0.3), width: 0.5),
        boxShadow: cardShadowElevated,
      );

  static BoxDecoration get cardDecorationSubtle => BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(radiusLg),
        border: Border.all(color: border.withOpacity(0.4), width: 0.5),
        boxShadow: cardShadowSubtle,
      );

  /// Status badge decoration
  static BoxDecoration statusBadge(Color color) => BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(radiusFull),
      );

  /// Section icon container
  static BoxDecoration iconContainer(Color color) => BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(radiusMd),
      );

  /// Tinted surface container (for section backgrounds)
  static BoxDecoration tintedContainer(Color color) => BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(radiusLg),
        border: Border.all(color: color.withOpacity(0.12), width: 0.5),
      );

  // ── Reusable Text Styles ───────────────────────────────────────────────

  /// Section header style (e.g., "Overall Progress")
  static const TextStyle sectionTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: textPrimary,
    letterSpacing: -0.2,
  );

  /// Section subtitle style (e.g., "Module 1 • Day 1")
  static const TextStyle sectionSubtitle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: textSecondary,
    letterSpacing: 0.1,
  );

  /// Badge label style
  static const TextStyle badgeLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
  );

  /// Small label / caption
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: textTertiary,
  );
}
