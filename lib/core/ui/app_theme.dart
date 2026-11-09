import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'tokens/tokens.dart';

/// Configuración del tema de la aplicación.
///
/// Proporciona un tema oscuro basado en Material 3 con la paleta Kanagawa.
/// Usa Inter como fuente de texto y VeteColors para consistencia visual.
abstract class AppTheme {
  /// Tema oscuro de la aplicación.
  ///
  /// Configura:
  /// - Material 3 habilitado
  /// - VeteColors como extensión
  /// - GoogleFonts Inter para tipografía
  /// - ColorScheme.dark con colores de VeteColors
  static ThemeData get darkTheme {
    final veteColors = VeteColors.dark();

    // TextTheme base para fallback en tests
    final baseTextTheme = ThemeData.dark().textTheme;

    return ThemeData(
      useMaterial3: true,
      extensions: [veteColors],
      textTheme: GoogleFonts.interTextTheme(baseTextTheme),
      colorScheme: ColorScheme.dark(
        surface: veteColors.background,
        primary: veteColors.primary,
        secondary: veteColors.accent,
        error: veteColors.error,
        onPrimary: veteColors.onPrimary,
        onSurface: veteColors.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: veteColors.background,
      ),
    );
  }
}

