import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'tokens/tokens.dart';

/// Configuración global del tema de la aplicación.
///
/// Define el ColorScheme oficial de puntoVet y estandariza los componentes
/// (AppBar, Cards, inputs, botones y FAB) para que todas las pantallas
/// compartan la misma identidad visual.
///
/// **Paleta puntoVet:**
/// - Primario (Azul Oscuro `#0A2540`): AppBars, menús, encabezados y títulos.
/// - Acento (Azul Turquesa `#00B4D8`): botones de acción, badges, íconos y FAB.
/// - Superficies: Blanco (`#FFFFFF`) para tarjetas/contenedores y
///   Gris Claro (`#F8FAFC`) para el fondo de las pantallas.
abstract class AppTheme {
  /// Tema claro oficial de puntoVet (tema global de la app).
  static ThemeData get lightTheme {
    final veteColors = VeteColors.light();
    final radius = BorderRadius.circular(VeteRadii.md);

    // TextTheme base para fallback en tests.
    final baseTextTheme = ThemeData.light().textTheme;
    final textTheme = GoogleFonts.interTextTheme(baseTextTheme).apply(
      bodyColor: veteColors.textPrimary,
      displayColor: veteColors.primary,
    );

    return ThemeData(
      useMaterial3: true,
      extensions: [veteColors],
      textTheme: textTheme,
      colorScheme: ColorScheme.light(
        primary: veteColors.primary,
        onPrimary: veteColors.onPrimary,
        secondary: veteColors.accent,
        onSecondary: veteColors.onAccent,
        surface: veteColors.surface,
        onSurface: veteColors.textPrimary,
        error: veteColors.error,
        onError: veteColors.onPrimary,
        outline: veteColors.divider,
      ),
      scaffoldBackgroundColor: veteColors.background,
      appBarTheme: AppBarTheme(
        backgroundColor: veteColors.primary,
        foregroundColor: veteColors.onPrimary,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: veteColors.onPrimary),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: veteColors.onPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: veteColors.surface,
        elevation: 2,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: veteColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: VeteSpacing.md,
          vertical: VeteSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: veteColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: veteColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: veteColors.accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: veteColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: veteColors.error, width: 2),
        ),
        labelStyle: TextStyle(color: veteColors.textSecondary),
        floatingLabelStyle: TextStyle(color: veteColors.accent),
        hintStyle: TextStyle(color: veteColors.textSecondary),
        prefixIconColor: veteColors.textSecondary,
        suffixIconColor: veteColors.textSecondary,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: veteColors.accent,
          foregroundColor: veteColors.onAccent,
          disabledBackgroundColor: veteColors.accent.withValues(alpha: 0.4),
          disabledForegroundColor: veteColors.onAccent.withValues(alpha: 0.7),
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: VeteSpacing.xl,
            vertical: VeteSpacing.md,
          ),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: veteColors.accent),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: veteColors.accent,
        foregroundColor: veteColors.onAccent,
        elevation: 4,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: veteColors.surface,
        indicatorColor: veteColors.accent.withValues(alpha: 0.15),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? veteColors.accent : veteColors.textSecondary,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            color: selected ? veteColors.accent : veteColors.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
      ),
      dividerTheme: DividerThemeData(color: veteColors.divider),
    );
  }

  /// Alias heredado del tema global.
  ///
  /// Antes devolvía el tema oscuro Kanagawa; ahora la app usa [lightTheme]
  /// y este getter se conserva por compatibilidad.
  static ThemeData get darkTheme => lightTheme;
}
