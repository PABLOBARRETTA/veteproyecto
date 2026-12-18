import 'package:flutter/material.dart';

/// Paleta oficial de puntoVet para la aplicación.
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
/// **Palette:** puntoVet
/// - Primary: Azul Oscuro (#0A2540) — AppBars, menús, encabezados y títulos.
/// - Accent: Azul Turquesa (#00B4D8) — botones de acción, badges e íconos.
/// - Background: Gris Claro (#F8FAFC) — pantallas.
/// - Surface: Blanco (#FFFFFF) — tarjetas y contenedores.
@immutable
class VeteColors extends ThemeExtension<VeteColors> {
  /// Background color for Scaffold and main containers.
  final Color background;

  /// Color primario de marca (Azul Oscuro). AppBars, menús y títulos.
  final Color primary;

  /// Color de acento (Azul Turquesa). Botones de acción, badges, íconos y FAB.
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

  /// Crea la paleta clara oficial de puntoVet.
  factory VeteColors.light() {
    return const VeteColors(
      // Marca puntoVet
      background: Color(0xFFF8FAFC), // Gris claro
      primary: Color(0xFF0A2540), // Azul oscuro
      accent: Color(0xFF00B4D8), // Azul turquesa
      textPrimary: Color(0xFF0A2540),
      // Semánticos
      success: Color(0xFF16A34A),
      error: Color(0xFFDC2626),
      warning: Color(0xFFD97706),
      info: Color(0xFF00B4D8),
      // Derivados
      surface: Color(0xFFFFFFFF), // Blanco
      textSecondary: Color(0xFF64748B),
      divider: Color(0xFFE2E8F0),
      onPrimary: Color(0xFFFFFFFF),
      onAccent: Color(0xFFFFFFFF),
    );
  }

  /// Alias heredado. Devolvía la paleta Kanagawa Dragon; ahora se conserva
  /// únicamente por compatibilidad y devuelve la paleta oficial [light].
  factory VeteColors.dark() => VeteColors.light();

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
