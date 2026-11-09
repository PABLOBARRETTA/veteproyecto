import 'package:flutter/material.dart';

/// Kanagawa Dragon color palette for the Vete application.
///
/// Implements Flutter's [ThemeExtension] pattern to provide type-safe
/// access to custom colors throughout the app.
///
/// **Usage:**
/// ```dart
/// final colors = Theme.of(context).extension<VeteColors>()!;
/// Container(color: colors.background);
/// ```
///
/// **Palette:** Based on Kanagawa Dragon (dark theme)
/// - Background: Deep indigo (#181820)
/// - Primary: Soft purple (#938AA9)
/// - Accent: Sky blue (#7FB4CA)
/// - Success: Spring green (#76946A)
/// - Error: Autumn red (#C34043)
@immutable
class VeteColors extends ThemeExtension<VeteColors> {
  /// Background color for Scaffold and main containers.
  final Color background;

  /// Primary interactive color (buttons, borders, focus states).
  final Color primary;

  /// Accent color for primary CTAs and emphasis.
  final Color accent;

  /// Primary text color (high contrast).
  final Color textPrimary;

  /// Success state color (positive feedback, "Activo" chips).
  final Color success;

  /// Error state color (negative feedback, "Inactivo" chips).
  final Color error;

  /// Warning state color (alerts, caution messages).
  final Color warning;

  /// Info state color (tooltips, informational messages).
  final Color info;

  /// Surface color for elevated elements (Cards, AppBar).
  final Color surface;

  /// Secondary text color (disabled states, labels).
  final Color textSecondary;

  /// Divider and subtle border color.
  final Color divider;

  /// Text color for content displayed on [primary] background.
  final Color onPrimary;

  /// Text color for content displayed on [accent] background.
  final Color onAccent;

  const VeteColors({
    required this.background,
    required this.primary,
    required this.accent,
    required this.textPrimary,
    required this.success,
    required this.error,
    required this.warning,
    required this.info,
    required this.surface,
    required this.textSecondary,
    required this.divider,
    required this.onPrimary,
    required this.onAccent,
  });

  /// Creates the dark theme variant with Kanagawa Dragon palette.
  factory VeteColors.dark() {
    return const VeteColors(
      // Primarios
      background: Color(0xFF181820),
      primary: Color(0xFF938AA9),
      accent: Color(0xFF7FB4CA),
      textPrimary: Color(0xFFC5C9C5),
      // Semánticos
      success: Color(0xFF76946A),
      error: Color(0xFFC34043),
      warning: Color(0xFFFFA066),
      info: Color(0xFF7FB4CA),
      // Derivados
      surface: Color(0xFF1F1F28),
      textSecondary: Color(0xFF727169),
      divider: Color(0xFF2A2A37),
      onPrimary: Color(0xFF181820),
      onAccent: Color(0xFF181820),
    );
  }

  @override
  VeteColors copyWith({
    Color? background,
    Color? primary,
    Color? accent,
    Color? textPrimary,
    Color? success,
    Color? error,
    Color? warning,
    Color? info,
    Color? surface,
    Color? textSecondary,
    Color? divider,
    Color? onPrimary,
    Color? onAccent,
  }) {
    return VeteColors(
      background: background ?? this.background,
      primary: primary ?? this.primary,
      accent: accent ?? this.accent,
      textPrimary: textPrimary ?? this.textPrimary,
      success: success ?? this.success,
      error: error ?? this.error,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      surface: surface ?? this.surface,
      textSecondary: textSecondary ?? this.textSecondary,
      divider: divider ?? this.divider,
      onPrimary: onPrimary ?? this.onPrimary,
      onAccent: onAccent ?? this.onAccent,
    );
  }

  @override
  VeteColors lerp(ThemeExtension<VeteColors>? other, double t) {
    if (other is! VeteColors) {
      return this;
    }
    return VeteColors(
      background: Color.lerp(background, other.background, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      success: Color.lerp(success, other.success, t)!,
      error: Color.lerp(error, other.error, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
    );
  }
}
