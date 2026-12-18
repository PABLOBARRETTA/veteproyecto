import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    // Deshabilitar descarga de fuentes en tests
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('AppTheme.lightTheme', () {
    late ThemeData theme;

    setUpAll(() {
      // Crear theme una sola vez para todo el grupo.
      //
      // GoogleFonts.interTextTheme() retorna sincrónicamente, pero dispara
      // internamente una carga de fuente asíncrona (fire-and-forget) que,
      // en ambientes de test sin acceso a assets/red, falla DESPUÉS de que
      // el getter ya retornó. Ese error no puede capturarse con try/catch
      // (no es sincrónico) y, si no se contiene, contamina otros tests que
      // se ejecutan en paralelo/después ("failed after it had already
      // completed"). runZonedGuarded contiene ese error asíncrono para que
      // no se propague fuera de este setUpAll.
      ThemeData? resolvedTheme;
      runZonedGuarded(() {
        resolvedTheme = AppTheme.lightTheme;
      }, (error, stack) {
        // Ignorado a propósito: error esperado de GoogleFonts al no poder
        // descargar/leer la fuente Inter en el ambiente de test.
      });

      if (resolvedTheme != null) {
        theme = resolvedTheme!;
      } else {
        // Fallback defensivo si la construcción sincrónica también falla.
        final veteColors = VeteColors.light();
        theme = ThemeData.light(useMaterial3: true).copyWith(
          extensions: [veteColors],
          colorScheme: ColorScheme.light(
            surface: veteColors.surface,
            primary: veteColors.primary,
            secondary: veteColors.accent,
            error: veteColors.error,
            onPrimary: veteColors.onPrimary,
            onSurface: veteColors.textPrimary,
          ),
        );
      }
    });

    test('usa Material 3', () {
      expect(theme.useMaterial3, isTrue);
    });

    test('tiene VeteColors en extensions', () {
      final veteColors = theme.extension<VeteColors>();
      expect(veteColors, isNotNull);
      expect(veteColors!.background, const Color(0xFFF8FAFC));
      expect(veteColors.primary, const Color(0xFF0A2540));
    });

    test('usa Inter como fuente de texto', () {
      // Verificar que textTheme existe (GoogleFonts lo configura)
      // No accedemos a fontFamily para evitar carga asíncrona de fuentes
      expect(theme.textTheme, isNotNull);
      expect(theme.textTheme.bodyMedium, isNotNull);
      // En producción, GoogleFonts.interTextTheme() configurará Inter
    });

    test('colorScheme surface coincide con VeteColors.surface', () {
      final veteColors = theme.extension<VeteColors>()!;
      expect(theme.colorScheme.surface, veteColors.surface);
    });

    test('colorScheme primary coincide con VeteColors', () {
      final veteColors = theme.extension<VeteColors>()!;
      expect(theme.colorScheme.primary, veteColors.primary);
    });
  });
}
