import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';

void main() {
  group('TurnoEstado Enum', () {
    // Tabla de transiciones (03-spec.md §3.2):
    // Desde \ Hacia | Pendiente | Confirmado | Cancelado | Atendido | Ausente
    // Pendiente      |   -       |    OK      |    OK     |   NO     |   NO
    // Confirmado     |   NO      |    -       |    OK     |   OK     |   OK
    // Cancelado      |   NO      |    NO      |    -      |   NO     |   NO
    // Atendido       |   NO      |    NO      |    NO     |   -      |   NO
    // Ausente        |   NO      |    NO      |    NO     |   NO     |   -
    final transicionesEsperadas = <TurnoEstado, Map<TurnoEstado, bool>>{
      TurnoEstado.pendiente: {
        TurnoEstado.pendiente: false,
        TurnoEstado.confirmado: true,
        TurnoEstado.cancelado: true,
        TurnoEstado.atendido: false,
        TurnoEstado.ausente: false,
      },
      TurnoEstado.confirmado: {
        TurnoEstado.pendiente: false,
        TurnoEstado.confirmado: false,
        TurnoEstado.cancelado: true,
        TurnoEstado.atendido: true,
        TurnoEstado.ausente: true,
      },
      TurnoEstado.cancelado: {
        TurnoEstado.pendiente: false,
        TurnoEstado.confirmado: false,
        TurnoEstado.cancelado: false,
        TurnoEstado.atendido: false,
        TurnoEstado.ausente: false,
      },
      TurnoEstado.atendido: {
        TurnoEstado.pendiente: false,
        TurnoEstado.confirmado: false,
        TurnoEstado.cancelado: false,
        TurnoEstado.atendido: false,
        TurnoEstado.ausente: false,
      },
      TurnoEstado.ausente: {
        TurnoEstado.pendiente: false,
        TurnoEstado.confirmado: false,
        TurnoEstado.cancelado: false,
        TurnoEstado.atendido: false,
        TurnoEstado.ausente: false,
      },
    };

    test('canTransitionTo cubre las 25 combinaciones de la tabla de transiciones', () {
      for (final desde in TurnoEstado.values) {
        for (final hacia in TurnoEstado.values) {
          final esperado = transicionesEsperadas[desde]![hacia]!;
          expect(
            desde.canTransitionTo(hacia),
            esperado,
            reason: '$desde -> $hacia debería ser $esperado',
          );
        }
      }
    });

    test('estados terminales (Cancelado/Atendido/Ausente) no permiten ninguna transición saliente', () {
      const terminales = [
        TurnoEstado.cancelado,
        TurnoEstado.atendido,
        TurnoEstado.ausente,
      ];
      for (final terminal in terminales) {
        for (final hacia in TurnoEstado.values) {
          expect(
            terminal.canTransitionTo(hacia),
            isFalse,
            reason: 'Estado terminal $terminal no debe permitir transición a $hacia',
          );
        }
      }
    });

    test('should serialize and deserialize from string correctly', () {
      for (final estado in TurnoEstado.values) {
        final json = estado.toJson();
        final deserialized = TurnoEstadoExtension.fromJson(json);
        expect(deserialized, estado, reason: 'Roundtrip debe preservar valor');
      }

      expect(
        () => TurnoEstadoExtension.fromJson('invalid'),
        throwsArgumentError,
        reason: 'Debe lanzar error con string inválido',
      );
    });
  });
}
