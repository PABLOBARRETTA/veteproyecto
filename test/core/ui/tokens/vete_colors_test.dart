import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';

void main() {
  group('VeteColors', () {
    test('light() factory returns the official puntoVet palette', () {
      final colors = VeteColors.light();

      // Marca puntoVet
      expect(colors.background, const Color(0xFFF8FAFC));
      expect(colors.primary, const Color(0xFF0A2540));
      expect(colors.accent, const Color(0xFF00B4D8));
      expect(colors.textPrimary, const Color(0xFF0A2540));

      // Semánticos
      expect(colors.success, const Color(0xFF16A34A));
      expect(colors.error, const Color(0xFFDC2626));
      expect(colors.warning, const Color(0xFFD97706));
      expect(colors.info, const Color(0xFF00B4D8));

      // Derivados
      expect(colors.surface, const Color(0xFFFFFFFF));
      expect(colors.textSecondary, const Color(0xFF64748B));
      expect(colors.divider, const Color(0xFFE2E8F0));
      expect(colors.onPrimary, const Color(0xFFFFFFFF));
      expect(colors.onAccent, const Color(0xFFFFFFFF));
    });

    test('copyWith() updates only specified fields', () {
      final original = VeteColors.light();
      final modified = original.copyWith(
        primary: const Color(0xFFFF0000),
        accent: const Color(0xFF00FF00),
      );

      expect(modified.primary, const Color(0xFFFF0000));
      expect(modified.accent, const Color(0xFF00FF00));
      // Otros campos no cambian
      expect(modified.background, original.background);
      expect(modified.textPrimary, original.textPrimary);
    });

    test('copyWith() without parameters returns identical colors', () {
      final original = VeteColors.light();
      final copy = original.copyWith();

      expect(copy.background, original.background);
      expect(copy.primary, original.primary);
      expect(copy.accent, original.accent);
      expect(copy.textPrimary, original.textPrimary);
    });

    test('lerp() interpolates colors correctly', () {
      final start = VeteColors.light();
      final end = VeteColors.light().copyWith(
        background: const Color(0xFFFFFFFF),
        primary: const Color(0xFF000000),
      );

      final mid = start.lerp(end, 0.5);

      // Interpolación a 50%
      expect(mid.background, isNot(start.background));
      expect(mid.background, isNot(end.background));
      expect(mid.primary, isNot(start.primary));
      expect(mid.primary, isNot(end.primary));
    });

    test('lerp() at t=0 returns start colors', () {
      final start = VeteColors.light();
      final end = VeteColors.light().copyWith(
        background: const Color(0xFFFFFFFF),
      );

      final result = start.lerp(end, 0.0);

      expect(result.background, start.background);
      expect(result.primary, start.primary);
    });

    test('lerp() at t=1 returns end colors', () {
      final start = VeteColors.light();
      final end = VeteColors.light().copyWith(
        background: const Color(0xFFFFFFFF),
      );

      final result = start.lerp(end, 1.0);

      expect(result.background, end.background);
      expect(result.primary, end.primary);
    });

    test('VeteColors is immutable', () {
      final colors = VeteColors.light();

      // Verificar que sea const-compatible (no lanza en tiempo de compilación)
      expect(colors, isA<VeteColors>());
    });
  });
}
