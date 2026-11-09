import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';

void main() {
  group('Turno domain exceptions', () {
    test('TurnoOverlapException implementa Exception y expone message', () {
      final ex = TurnoOverlapException('mensaje de solapamiento');
      expect(ex, isA<Exception>());
      expect(ex.message, 'mensaje de solapamiento');
    });

    test('TurnoNotFoundException implementa Exception y expone turnoId', () {
      final ex = TurnoNotFoundException('turno-123');
      expect(ex, isA<Exception>());
      expect(ex.turnoId, 'turno-123');
    });

    test('VeterinarioNotFoundException implementa Exception y expone veterinarioId', () {
      final ex = VeterinarioNotFoundException('vet-123');
      expect(ex, isA<Exception>());
      expect(ex.veterinarioId, 'vet-123');
    });

    test('VeterinarioInactivoException implementa Exception y expone veterinarioId', () {
      final ex = VeterinarioInactivoException('vet-456');
      expect(ex, isA<Exception>());
      expect(ex.veterinarioId, 'vet-456');
    });

    test('InvalidTurnoTransitionException implementa Exception y expone desde/hasta', () {
      final ex = InvalidTurnoTransitionException(
        TurnoEstado.pendiente,
        TurnoEstado.atendido,
      );
      expect(ex, isA<Exception>());
      expect(ex.desde, TurnoEstado.pendiente);
      expect(ex.hasta, TurnoEstado.atendido);
    });

    test('ListaEsperaEntryNotFoundException implementa Exception y expone entryId', () {
      final ex = ListaEsperaEntryNotFoundException('entry-789');
      expect(ex, isA<Exception>());
      expect(ex.entryId, 'entry-789');
    });
  });
}
