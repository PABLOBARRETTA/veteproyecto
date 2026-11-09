import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/data/models/turno_collection.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';

void main() {
  group('TurnoCollection', () {
    test('fromEntity/toEntity round-trip con todos los campos presentes', () {
      final turno = Turno(
        id: 'turno-1',
        mascotaId: 'mascota-1',
        veterinarioId: 'vet-1',
        fechaHoraInicio: DateTime(2026, 10, 2, 10, 0),
        fechaHoraFin: DateTime(2026, 10, 2, 11, 0),
        estado: TurnoEstado.confirmado,
        motivo: 'Control anual',
        observaciones: 'Paciente nervioso',
        fechaAlta: DateTime(2026, 9, 1),
        fechaUltimaModificacion: DateTime(2026, 9, 15),
      );

      final collection = TurnoCollection.fromEntity(turno);
      final result = collection.toEntity();

      expect(result.id, turno.id);
      expect(result.mascotaId, turno.mascotaId);
      expect(result.veterinarioId, turno.veterinarioId);
      expect(result.fechaHoraInicio, turno.fechaHoraInicio);
      expect(result.fechaHoraFin, turno.fechaHoraFin);
      expect(result.estado, turno.estado);
      expect(result.motivo, turno.motivo);
      expect(result.observaciones, turno.observaciones);
      expect(result.fechaAlta, turno.fechaAlta);
      expect(result.fechaUltimaModificacion, turno.fechaUltimaModificacion);
    });

    test('fromEntity/toEntity round-trip con campos nullable en null', () {
      final turno = Turno(
        id: 'turno-2',
        mascotaId: 'mascota-2',
        veterinarioId: 'vet-2',
        fechaHoraInicio: DateTime(2026, 10, 3, 9, 0),
        fechaHoraFin: DateTime(2026, 10, 3, 9, 30),
        estado: TurnoEstado.pendiente,
        motivo: 'Vacunación',
        fechaAlta: DateTime(2026, 10, 1),
      );

      final collection = TurnoCollection.fromEntity(turno);
      final result = collection.toEntity();

      expect(result.observaciones, isNull);
      expect(result.fechaUltimaModificacion, isNull);
      expect(result.id, turno.id);
      expect(result.estado, TurnoEstado.pendiente);
    });

    test('toEntity preserva el estado correcto tras serializar a string', () {
      final collection = TurnoCollection(
        id: 'turno-3',
        mascotaId: 'mascota-3',
        veterinarioId: 'vet-3',
        fechaHoraInicio: DateTime(2026, 10, 4, 15, 0),
        fechaHoraFin: DateTime(2026, 10, 4, 16, 0),
        estado: 'cancelado',
        motivo: 'Revisión',
        fechaAlta: DateTime(2026, 10, 1),
      );

      final entity = collection.toEntity();

      expect(entity.estado, TurnoEstado.cancelado);
    });
  });
}
