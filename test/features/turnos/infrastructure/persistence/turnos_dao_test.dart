import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/turnos/data/models/turno_collection.dart';
import 'package:veteproyecto/features/turnos/infrastructure/persistence/turnos_dao.dart';

void main() {
  late Box<TurnoCollection> box;
  late TurnosDao dao;
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_turnos_dao_test_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(TurnoCollectionAdapter());
  });

  setUp(() async {
    box = await Hive.openBox<TurnoCollection>(
      'test_turnos_${DateTime.now().microsecondsSinceEpoch}',
    );
    dao = TurnosDao(box);
  });

  tearDown(() async {
    await box.clear();
    await box.close();
  });

  tearDownAll(() async {
    await Hive.close();
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      await tempDir.delete(recursive: true);
    } catch (e) {
      // Windows a veces no libera el handle a tiempo; no debe fallar el test por esto
      debugPrint('Warning: no se pudo borrar tempDir (no crítico): $e');
    }
  });

  TurnoCollection buildTurno({
    required String id,
    required String mascotaId,
    required String veterinarioId,
    required DateTime fechaHoraInicio,
    required DateTime fechaHoraFin,
    String estado = 'pendiente',
    String motivo = 'Consulta general',
  }) {
    return TurnoCollection(
      id: id,
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      fechaHoraInicio: fechaHoraInicio,
      fechaHoraFin: fechaHoraFin,
      estado: estado,
      motivo: motivo,
      fechaAlta: DateTime(2026, 9, 1),
    );
  }

  group('TurnosDao.create / getById', () {
    test('crea un turno y lo recupera por id', () async {
      final turno = buildTurno(
        id: 't1',
        mascotaId: 'm1',
        veterinarioId: 'v1',
        fechaHoraInicio: DateTime(2026, 9, 10, 10, 0),
        fechaHoraFin: DateTime(2026, 9, 10, 11, 0),
      );

      await dao.create(turno);
      final retrieved = dao.getById('t1');

      expect(retrieved, isNotNull);
      expect(retrieved!.id, 't1');
      expect(retrieved.mascotaId, 'm1');
      expect(retrieved.veterinarioId, 'v1');
    });

    test('getById devuelve null si no existe', () {
      expect(dao.getById('no-existe'), isNull);
    });
  });

  group('TurnosDao.getByRangoFecha', () {
    test('Esc.8.1 — turno totalmente contenido en el rango queda incluido', () async {
      final t1 = buildTurno(
        id: 't1',
        mascotaId: 'm1',
        veterinarioId: 'v1',
        fechaHoraInicio: DateTime(2026, 9, 10, 10, 0),
        fechaHoraFin: DateTime(2026, 9, 10, 11, 0),
      );
      await dao.create(t1);

      final result = dao.getByRangoFecha(
        DateTime(2026, 9, 10, 0, 0),
        DateTime(2026, 9, 10, 23, 59),
      );

      expect(result.map((t) => t.id), contains('t1'));
    });

    test('Esc.8.2 — turno fuera del rango consultado queda excluido', () async {
      final t1 = buildTurno(
        id: 't1',
        mascotaId: 'm1',
        veterinarioId: 'v1',
        fechaHoraInicio: DateTime(2026, 9, 10, 10, 0),
        fechaHoraFin: DateTime(2026, 9, 10, 11, 0),
      );
      await dao.create(t1);

      final result = dao.getByRangoFecha(
        DateTime(2026, 9, 11, 0, 0),
        DateTime(2026, 9, 11, 23, 59),
      );

      expect(result.map((t) => t.id), isNot(contains('t1')));
    });

    test(
      'Esc.8.3 — turno que cruza medianoche queda incluido (su inicio intersecta el rango)',
      () async {
        final t1 = buildTurno(
          id: 't1',
          mascotaId: 'm1',
          veterinarioId: 'v1',
          fechaHoraInicio: DateTime(2026, 9, 10, 23, 30),
          fechaHoraFin: DateTime(2026, 9, 11, 0, 30),
        );
        await dao.create(t1);

        final result = dao.getByRangoFecha(
          DateTime(2026, 9, 10, 0, 0),
          DateTime(2026, 9, 10, 23, 59),
        );

        expect(result.map((t) => t.id), contains('t1'));
      },
    );

    test(
      'Caso borde medianoche exacta — turno que empieza EXACTAMENTE cuando '
      'termina el rango consultado queda excluido (contiguo, no intersección, '
      'consistente con semántica estricta [inicio, fin) de ValidateTurnoOverlapUseCase)',
      () async {
        // T1 empieza justo a medianoche del día siguiente al límite del rango.
        final t1 = buildTurno(
          id: 't1',
          mascotaId: 'm1',
          veterinarioId: 'v1',
          fechaHoraInicio: DateTime(2026, 9, 11, 0, 0),
          fechaHoraFin: DateTime(2026, 9, 11, 1, 0),
        );
        await dao.create(t1);

        // El rango consultado termina exactamente donde T1 empieza.
        final result = dao.getByRangoFecha(
          DateTime(2026, 9, 10, 0, 0),
          DateTime(2026, 9, 11, 0, 0),
        );

        expect(result.map((t) => t.id), isNot(contains('t1')));
      },
    );

    test(
      'Caso borde medianoche exacta — turno que termina EXACTAMENTE cuando '
      'empieza el rango consultado queda excluido de ese rango',
      () async {
        // T1 termina justo a medianoche, límite inicial del rango del día siguiente.
        final t1 = buildTurno(
          id: 't1',
          mascotaId: 'm1',
          veterinarioId: 'v1',
          fechaHoraInicio: DateTime(2026, 9, 10, 23, 0),
          fechaHoraFin: DateTime(2026, 9, 11, 0, 0),
        );
        await dao.create(t1);

        final result = dao.getByRangoFecha(
          DateTime(2026, 9, 11, 0, 0),
          DateTime(2026, 9, 11, 23, 59),
        );

        expect(result.map((t) => t.id), isNot(contains('t1')));
      },
    );

    test('Esc.8.4 — rango vacío devuelve lista vacía (no null, no excepción)', () {
      final result = dao.getByRangoFecha(
        DateTime(2026, 9, 10, 0, 0),
        DateTime(2026, 9, 10, 23, 59),
      );

      expect(result, isNotNull);
      expect(result, isEmpty);
    });
  });

  group('TurnosDao.getByVeterinario', () {
    test('devuelve solo los turnos del veterinario solicitado', () async {
      final t1 = buildTurno(
        id: 't1',
        mascotaId: 'm1',
        veterinarioId: 'v1',
        fechaHoraInicio: DateTime(2026, 9, 10, 10, 0),
        fechaHoraFin: DateTime(2026, 9, 10, 11, 0),
      );
      final t2 = buildTurno(
        id: 't2',
        mascotaId: 'm2',
        veterinarioId: 'v2',
        fechaHoraInicio: DateTime(2026, 9, 10, 12, 0),
        fechaHoraFin: DateTime(2026, 9, 10, 13, 0),
      );
      await dao.create(t1);
      await dao.create(t2);

      final result = dao.getByVeterinario('v1');

      expect(result.map((t) => t.id), equals(['t1']));
    });
  });

  group('TurnosDao.getByMascotaId', () {
    test('devuelve solo los turnos de la mascota solicitada', () async {
      final t1 = buildTurno(
        id: 't1',
        mascotaId: 'm1',
        veterinarioId: 'v1',
        fechaHoraInicio: DateTime(2026, 9, 10, 10, 0),
        fechaHoraFin: DateTime(2026, 9, 10, 11, 0),
      );
      final t2 = buildTurno(
        id: 't2',
        mascotaId: 'm2',
        veterinarioId: 'v1',
        fechaHoraInicio: DateTime(2026, 9, 10, 12, 0),
        fechaHoraFin: DateTime(2026, 9, 10, 13, 0),
      );
      await dao.create(t1);
      await dao.create(t2);

      final result = dao.getByMascotaId('m2');

      expect(result.map((t) => t.id), equals(['t2']));
    });
  });

  group('TurnosDao.update', () {
    test('actualiza un turno existente y persiste los cambios', () async {
      final original = buildTurno(
        id: 't1',
        mascotaId: 'm1',
        veterinarioId: 'v1',
        fechaHoraInicio: DateTime(2026, 9, 10, 10, 0),
        fechaHoraFin: DateTime(2026, 9, 10, 11, 0),
      );
      await dao.create(original);

      final actualizado = buildTurno(
        id: 't1',
        mascotaId: 'm1',
        veterinarioId: 'v1',
        fechaHoraInicio: DateTime(2026, 9, 10, 14, 0),
        fechaHoraFin: DateTime(2026, 9, 10, 15, 0),
        estado: 'confirmado',
      );

      await dao.update(actualizado);
      final retrieved = dao.getById('t1');

      expect(retrieved!.estado, 'confirmado');
      expect(retrieved.fechaHoraInicio, DateTime(2026, 9, 10, 14, 0));
      expect(retrieved.fechaHoraFin, DateTime(2026, 9, 10, 15, 0));
    });
  });
}
