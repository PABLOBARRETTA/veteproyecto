import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_estado.dart';

void main() {
  group('ListaEsperaEntry Entity', () {
    test('should create entry with veterinarioId', () {
      final fecha = DateTime(2026, 9, 1, 10, 0);
      final entry = ListaEsperaEntry(
        id: 'entry-1',
        mascotaId: 'mascota-1',
        veterinarioId: 'vet-1',
        motivo: 'Vacunación',
        fechaSolicitud: fecha,
        estado: ListaEsperaEstado.esperando,
      );

      expect(entry.id, 'entry-1');
      expect(entry.mascotaId, 'mascota-1');
      expect(entry.veterinarioId, 'vet-1');
      expect(entry.motivo, 'Vacunación');
      expect(entry.fechaSolicitud, fecha);
      expect(entry.estado, ListaEsperaEstado.esperando);
      expect(entry.observaciones, isNull);
    });

    test('should create entry sin veterinarioId (sin preferencia)', () {
      final entry = ListaEsperaEntry(
        id: 'entry-2',
        mascotaId: 'mascota-2',
        motivo: 'Control general',
        fechaSolicitud: DateTime.now(),
        estado: ListaEsperaEstado.esperando,
      );

      expect(entry.veterinarioId, isNull);
    });

    test('ListaEsperaEntry.create() inicia en esperando con fechaSolicitud=now', () {
      final before = DateTime.now();
      final entry = ListaEsperaEntry.create(
        mascotaId: 'mascota-3',
        motivo: 'Control',
      );
      final after = DateTime.now();

      expect(entry.id, isNotEmpty);
      expect(entry.id.length, 36);
      expect(entry.estado, ListaEsperaEstado.esperando);
      expect(
        entry.fechaSolicitud.isAfter(before.subtract(const Duration(seconds: 1))),
        isTrue,
      );
      expect(
        entry.fechaSolicitud.isBefore(after.add(const Duration(seconds: 1))),
        isTrue,
      );
    });

    test('should throw ArgumentError when motivo.length < 3', () {
      expect(
        () => ListaEsperaEntry(
          id: 'entry-x',
          mascotaId: 'mascota-x',
          motivo: 'ab',
          fechaSolicitud: DateTime.now(),
          estado: ListaEsperaEstado.esperando,
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('Motivo debe tener al menos 3 caracteres'),
        )),
      );
    });

    test('should throw ArgumentError when mascotaId is empty', () {
      expect(
        () => ListaEsperaEntry(
          id: 'entry-x',
          mascotaId: '   ',
          motivo: 'Control general',
          fechaSolicitud: DateTime.now(),
          estado: ListaEsperaEstado.esperando,
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('mascotaId requerido'),
        )),
      );
    });

    test('copyWith reemplaza únicamente los campos indicados', () {
      final original = ListaEsperaEntry.create(
        mascotaId: 'mascota-1',
        motivo: 'Control',
      );
      final copia = original.copyWith(estado: ListaEsperaEstado.promovida);

      expect(copia.id, original.id);
      expect(copia.estado, ListaEsperaEstado.promovida);
      expect(copia.mascotaId, original.mascotaId);
      expect(copia.motivo, original.motivo);
    });
  });
}
