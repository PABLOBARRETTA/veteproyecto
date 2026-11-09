import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/tokens/vete_radii.dart';
import 'package:veteproyecto/core/ui/tokens/vete_spacing.dart';

void main() {
  group('VeteSpacing', () {
    test('has 7 spacing constants with correct values', () {
      expect(VeteSpacing.xs, 4.0);
      expect(VeteSpacing.sm, 8.0);
      expect(VeteSpacing.md, 12.0);
      expect(VeteSpacing.lg, 16.0);
      expect(VeteSpacing.xl, 24.0);
      expect(VeteSpacing.xxl, 32.0);
      expect(VeteSpacing.xxxl, 48.0);
    });

    test('spacing values follow progressive scale', () {
      expect(VeteSpacing.xs < VeteSpacing.sm, isTrue);
      expect(VeteSpacing.sm < VeteSpacing.md, isTrue);
      expect(VeteSpacing.md < VeteSpacing.lg, isTrue);
      expect(VeteSpacing.lg < VeteSpacing.xl, isTrue);
      expect(VeteSpacing.xl < VeteSpacing.xxl, isTrue);
      expect(VeteSpacing.xxl < VeteSpacing.xxxl, isTrue);
    });
  });

  group('VeteRadii', () {
    test('has 4 radius constants with correct values', () {
      expect(VeteRadii.sm, 8.0);
      expect(VeteRadii.md, 12.0);
      expect(VeteRadii.lg, 16.0);
      expect(VeteRadii.full, 9999.0);
    });

    test('radius values follow progressive scale (except full)', () {
      expect(VeteRadii.sm < VeteRadii.md, isTrue);
      expect(VeteRadii.md < VeteRadii.lg, isTrue);
      expect(VeteRadii.lg < VeteRadii.full, isTrue);
    });

    test('md is the unified standard radius', () {
      // REQ-002 especifica md como estándar para cards/buttons
      expect(VeteRadii.md, 12.0);
    });

    test('full radius creates pill shapes', () {
      // full debe ser suficientemente grande para crear bordes circulares
      expect(VeteRadii.full, greaterThan(1000.0));
    });
  });
}
