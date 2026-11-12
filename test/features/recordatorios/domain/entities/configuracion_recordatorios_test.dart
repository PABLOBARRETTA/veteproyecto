import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';

void main() {
  group('ConfiguracionRecordatorios — REQ-002', () {
    test('valores por defecto: turnos 48 h y sanitarias 30 días', () {
      const config = ConfiguracionRecordatorios();

      expect(config.anticipacionTurnosHoras, 48);
      expect(config.anticipacionSanitariasDias, 30);
      expect(config.turnosActivos, isTrue);
      expect(config.sanitariasActivas, isTrue);
      expect(config.esValida, isTrue);
    });

    test('cero o negativo en turnos es inválido', () {
      const cero = ConfiguracionRecordatorios(anticipacionTurnosHoras: 0);
      const negativo = ConfiguracionRecordatorios(anticipacionTurnosHoras: -5);

      expect(cero.anticipacionTurnosValida, isFalse);
      expect(negativo.anticipacionTurnosValida, isFalse);
      expect(cero.esValida, isFalse);
    });

    test('turnos por encima del máximo es inválido', () {
      const config = ConfiguracionRecordatorios(anticipacionTurnosHoras: 721);

      expect(config.anticipacionTurnosValida, isFalse);
    });

    test('sanitarias fuera de rango es inválido', () {
      const cero = ConfiguracionRecordatorios(anticipacionSanitariasDias: 0);
      const alto = ConfiguracionRecordatorios(anticipacionSanitariasDias: 366);

      expect(cero.anticipacionSanitariasValida, isFalse);
      expect(alto.anticipacionSanitariasValida, isFalse);
    });

    test('copyWith reemplaza solo los campos indicados', () {
      const original = ConfiguracionRecordatorios();
      final copia = original.copyWith(
        anticipacionTurnosHoras: 24,
        turnosActivos: false,
      );

      expect(copia.anticipacionTurnosHoras, 24);
      expect(copia.turnosActivos, isFalse);
      expect(copia.anticipacionSanitariasDias, 30);
      expect(copia.sanitariasActivas, isTrue);
    });
  });
}
