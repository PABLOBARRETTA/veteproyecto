import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_estado.dart';

void main() {
  group('ListaEsperaEstado Enum', () {
    test('expone los 3 valores esperando/promovida/cancelada', () {
      expect(ListaEsperaEstado.values, hasLength(3));
      expect(ListaEsperaEstado.values, contains(ListaEsperaEstado.esperando));
      expect(ListaEsperaEstado.values, contains(ListaEsperaEstado.promovida));
      expect(ListaEsperaEstado.values, contains(ListaEsperaEstado.cancelada));
    });

    test('should serialize and deserialize from string correctly', () {
      for (final estado in ListaEsperaEstado.values) {
        final json = estado.toJson();
        final deserialized = ListaEsperaEstadoExtension.fromJson(json);
        expect(deserialized, estado, reason: 'Roundtrip debe preservar valor');
      }

      expect(
        () => ListaEsperaEstadoExtension.fromJson('invalid'),
        throwsArgumentError,
        reason: 'Debe lanzar error con string inválido',
      );
    });

    test('toJson usa name (esperando/promovida/cancelada)', () {
      expect(ListaEsperaEstado.esperando.toJson(), 'esperando');
      expect(ListaEsperaEstado.promovida.toJson(), 'promovida');
      expect(ListaEsperaEstado.cancelada.toJson(), 'cancelada');
    });
  });
}
