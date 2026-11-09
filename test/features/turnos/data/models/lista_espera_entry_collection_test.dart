import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/data/models/lista_espera_entry_collection.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_estado.dart';

void main() {
  group('ListaEsperaEntryCollection', () {
    test('fromEntity/toEntity round-trip con veterinarioId presente y estado promovida', () {
      final entry = ListaEsperaEntry(
        id: 'lista-1',
        mascotaId: 'mascota-1',
        veterinarioId: 'vet-1',
        motivo: 'Control de rutina',
        fechaSolicitud: DateTime(2026, 9, 1, 10, 30),
        estado: ListaEsperaEstado.promovida,
        observaciones: 'Prefiere turno mañana',
      );

      final collection = ListaEsperaEntryCollection.fromEntity(entry);
      final result = collection.toEntity();

      expect(result.id, entry.id);
      expect(result.mascotaId, entry.mascotaId);
      expect(result.veterinarioId, entry.veterinarioId);
      expect(result.motivo, entry.motivo);
      expect(result.fechaSolicitud, entry.fechaSolicitud);
      expect(result.estado, entry.estado);
      expect(result.observaciones, entry.observaciones);
    });

    test('fromEntity/toEntity round-trip con veterinarioId y observaciones en null', () {
      final entry = ListaEsperaEntry(
        id: 'lista-2',
        mascotaId: 'mascota-2',
        motivo: 'Vacunación',
        fechaSolicitud: DateTime(2026, 9, 2),
        estado: ListaEsperaEstado.esperando,
      );

      final collection = ListaEsperaEntryCollection.fromEntity(entry);
      final result = collection.toEntity();

      expect(result.veterinarioId, isNull);
      expect(result.observaciones, isNull);
      expect(result.estado, ListaEsperaEstado.esperando);
    });

    test('toEntity preserva el estado cancelada tras round-trip', () {
      final collection = ListaEsperaEntryCollection(
        id: 'lista-3',
        mascotaId: 'mascota-3',
        motivo: 'Chequeo',
        fechaSolicitud: DateTime(2026, 9, 3),
        estado: ListaEsperaEstado.cancelada.toJson(),
      );

      final entity = collection.toEntity();

      expect(entity.estado, ListaEsperaEstado.cancelada);
    });
  });
}
