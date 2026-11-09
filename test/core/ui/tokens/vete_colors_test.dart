import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';

void main() {
  group('VeteColors', () {
    test('dark() factory returns correct Kanagawa Dragon colors', () {
      final colors = VeteColors.dark();

      // Primarios
      expect(colors.background, const Color(0xFF181820));
      expect(colors.primary, const Color(0xFF938AA9));
      expect(colors.accent, const Color(0xFF7FB4CA));
      expect(colors.textPrimary, const Color(0xFFC5C9C5));

      // Semánticos
      expect(colors.success, const Color(0xFF76946A));
      expect(colors.error, const Color(0xFFC34043));
      expect(colors.warning, const Color(0xFFFFA066));
      expect(colors.info, const Color(0xFF7FB4CA));

      // Derivados
      expect(colors.surface, const Color(0xFF1F1F28));
      expect(colors.textSecondary, const Color(0xFF727169));
      expect(colors.divider, const Color(0xFF2A2A37));
      expect(colors.onPrimary, const Color(0xFF181820));
      expect(colors.onAccent, const Color(0xFF181820));
    });

    test('copyWith() updates only specified fields', () {
      final original = VeteColors.dark();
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
      final original = VeteColors.dark();
      final copy = original.copyWith();

      expect(copy.background, original.background);
      expect(copy.primary, original.primary);
      expect(copy.accent, original.accent);
      expect(copy.textPrimary, original.textPrimary);
    });

    test('lerp() interpolates colors correctly', () {
      final start = VeteColors.dark();
      final end = VeteColors.dark().copyWith(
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
      final start = VeteColors.dark();
      final end = VeteColors.dark().copyWith(
        background: const Color(0xFFFFFFFF),
      );

      final result = start.lerp(end, 0.0);

      expect(result.background, start.background);
      expect(result.primary, start.primary);
    });

    test('lerp() at t=1 returns end colors', () {
      final start = VeteColors.dark();
      final end = VeteColors.dark().copyWith(
        background: const Color(0xFFFFFFFF),
      );

      final result = start.lerp(end, 1.0);

      expect(result.background, end.background);
      expect(result.primary, end.primary);
    });

    test('VeteColors is immutable', () {
      final colors = VeteColors.dark();

      // Verificar que sea const-compatible (no lanza en tiempo de compilación)
      expect(colors, isA<VeteColors>());
    });
  });
}
