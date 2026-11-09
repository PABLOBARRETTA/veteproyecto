import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';

void main() {
  group('ConsultaEstado Enum', () {
    test('should return correct Color for each estado', () {
      // Arrange
      final veteColors = VeteColors.dark();

      // Act & Assert
      expect(
        ConsultaEstado.pendiente.color(veteColors),
        veteColors.warning,
        reason: 'Pendiente debe usar color warning (amarillo)',
      );

      expect(
        ConsultaEstado.enCurso.color(veteColors),
        veteColors.info,
        reason: 'EnCurso debe usar color info (azul)',
      );

      expect(
        ConsultaEstado.finalizada.color(veteColors),
        veteColors.success,
        reason: 'Finalizada debe usar color success (verde)',
      );
    });

    test('should return correct label for each estado', () {
      // Act & Assert
      expect(
        ConsultaEstado.pendiente.label,
        'Pendiente',
        reason: 'Label en español con capitalización correcta',
      );

      expect(
        ConsultaEstado.enCurso.label,
        'En Curso',
        reason: 'Label en español con capitalización correcta',
      );

      expect(
        ConsultaEstado.finalizada.label,
        'Finalizada',
        reason: 'Label en español con capitalización correcta',
      );
    });

    test('should serialize and deserialize from string correctly', () {
      // Arrange
      const estados = ConsultaEstado.values;

      for (final estado in estados) {
        // Act
        final json = estado.toJson();
        final deserialized = ConsultaEstadoExtension.fromJson(json);

        // Assert
        expect(deserialized, estado, reason: 'Roundtrip debe preservar valor');
      }

      // Test edge case: invalid string
      expect(
        () => ConsultaEstadoExtension.fromJson('invalid'),
        throwsArgumentError,
        reason: 'Debe lanzar error con string inválido',
      );
    });
  });
}
