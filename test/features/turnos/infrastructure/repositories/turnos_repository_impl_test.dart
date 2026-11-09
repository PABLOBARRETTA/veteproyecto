import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/turnos/data/models/turno_collection.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart';
import 'package:veteproyecto/features/turnos/infrastructure/persistence/turnos_dao.dart';
import 'package:veteproyecto/features/turnos/infrastructure/repositories/turnos_repository_impl.dart';

void main() {
  late Box<TurnoCollection> box;
  late TurnosDao dao;
  late TurnosRepositoryImpl repository;
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_turnos_repo_test_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(TurnoCollectionAdapter());
  });

  setUp(() async {
    box = await Hive.openBox<TurnoCollection>(
      'test_turnos_repo_${DateTime.now().microsecondsSinceEpoch}',
    );
    dao = TurnosDao(box);
    repository = TurnosRepositoryImpl(dao, ValidateTurnoOverlapUseCase());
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

  Turno crearTurno({
    String? id,
    required String veterinarioId,
    required DateTime inicio,
    required DateTime fin,
    TurnoEstado estado = TurnoEstado.pendiente,
    String mascotaId = 'm1',
  }) {
    final base = Turno.create(
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      fechaHoraInicio: inicio,
      fechaHoraFin: fin,
      motivo: 'Control',
      estado: estado,
    );
    return id == null ? base : base.copyWith(id: id);
  }

  group('TurnosRepositoryImpl.create / getById', () {
    test('crea un turno y lo recupera convertido a entity', () async {
      final turno = crearTurno(
        veterinarioId: 'v1',
        inicio: DateTime(2026, 5, 1, 10),
        fin: DateTime(2026, 5, 1, 11),
      );

      await repository.create(turno);
      final result = await repository.getById(turno.id);

      expect(result, isNotNull);
      expect(result, isA<Turno>());
      expect(result!.id, turno.id);
      expect(result.veterinarioId, 'v1');
      expect(result.estado, TurnoEstado.pendiente);

      // Confirma delegación real al DAO (no solo almacenamiento en memoria del test)
      final rawCollection = dao.getById(turno.id);
      expect(rawCollection, isNotNull);
      expect(rawCollection!.veterinarioId, 'v1');
    });

    test('getById devuelve null si no existe', () async {
      final result = await repository.getById('no-existe');
      expect(result, isNull);
    });
  });

  group('TurnosRepositoryImpl.create — verificación defensiva de solapamiento', () {
    test('lanza TurnoOverlapException y NO persiste si hay solapamiento real', () async {
      final existente = crearTurno(
        veterinarioId: 'v1',
        inicio: DateTime(2026, 5, 1, 10),
        fin: DateTime(2026, 5, 1, 11),
      );
      await repository.create(existente);

      final propuesto = crearTurno(
        veterinarioId: 'v1',
        inicio: DateTime(2026, 5, 1, 10, 30),
        fin: DateTime(2026, 5, 1, 11, 30),
      );

      expect(
        () => repository.create(propuesto),
        throwsA(isA<TurnoOverlapException>()),
      );

      // No debe haber persistido el turno propuesto
      final result = await repository.getById(propuesto.id);
      expect(result, isNull);
      // El existente sigue siendo el único turno persistido
      expect(dao.getByVeterinario('v1'), hasLength(1));
    });

    test('turnos contiguos (fin_A == inicio_B) NO se consideran solapamiento', () async {
      final existente = crearTurno(
        veterinarioId: 'v1',
        inicio: DateTime(2026, 5, 1, 10),
        fin: DateTime(2026, 5, 1, 11),
      );
      await repository.create(existente);

      final contiguo = crearTurno(
        veterinarioId: 'v1',
        inicio: DateTime(2026, 5, 1, 11),
        fin: DateTime(2026, 5, 1, 12),
      );

      await repository.create(contiguo);

      expect(dao.getByVeterinario('v1'), hasLength(2));
    });

    test('ignora turnos Cancelado del mismo veterinario al validar solapamiento', () async {
      final cancelado = crearTurno(
        veterinarioId: 'v1',
        inicio: DateTime(2026, 5, 1, 10),
        fin: DateTime(2026, 5, 1, 11),
        estado: TurnoEstado.cancelado,
      );
      await dao.create(TurnoCollection.fromEntity(cancelado));

      final propuesto = crearTurno(
        veterinarioId: 'v1',
        inicio: DateTime(2026, 5, 1, 10, 30),
        fin: DateTime(2026, 5, 1, 11, 30),
      );

      await repository.create(propuesto);

      final result = await repository.getById(propuesto.id);
      expect(result, isNotNull);
    });
  });

  group('TurnosRepositoryImpl.update — verificación defensiva de solapamiento', () {
    test('actualiza y persiste cambios vía DAO cuando no hay solapamiento', () async {
      final turno = crearTurno(
        veterinarioId: 'v1',
        inicio: DateTime(2026, 5, 1, 10),
        fin: DateTime(2026, 5, 1, 11),
      );
      await repository.create(turno);

      final reprogramado = turno.copyWith(
        fechaHoraInicio: DateTime(2026, 5, 1, 14),
        fechaHoraFin: DateTime(2026, 5, 1, 15),
      );
      await repository.update(reprogramado);

      final result = await repository.getById(turno.id);
      expect(result!.fechaHoraInicio, DateTime(2026, 5, 1, 14));
      expect(result.fechaHoraFin, DateTime(2026, 5, 1, 15));
    });

    test(
      'excluye el propio turno de la comparación (auto-exclusión, no se auto-rechaza)',
      () async {
        final turno = crearTurno(
          veterinarioId: 'v1',
          inicio: DateTime(2026, 5, 1, 10),
          fin: DateTime(2026, 5, 1, 11),
        );
        await repository.create(turno);

        final mismoHorario = turno.copyWith(
          fechaHoraInicio: DateTime(2026, 5, 1, 10, 15),
          fechaHoraFin: DateTime(2026, 5, 1, 11, 15),
        );

        await repository.update(mismoHorario);

        final result = await repository.getById(turno.id);
        expect(result!.fechaHoraInicio, DateTime(2026, 5, 1, 10, 15));
      },
    );

    test(
      'lanza TurnoOverlapException y NO persiste si colisiona con otro turno existente',
      () async {
        final t1 = crearTurno(
          veterinarioId: 'v1',
          inicio: DateTime(2026, 5, 1, 10),
          fin: DateTime(2026, 5, 1, 11),
        );
        final t2 = crearTurno(
          veterinarioId: 'v1',
          inicio: DateTime(2026, 5, 1, 14),
          fin: DateTime(2026, 5, 1, 15),
        );
        await repository.create(t1);
        await repository.create(t2);

        final reprogramado = t1.copyWith(
          fechaHoraInicio: DateTime(2026, 5, 1, 14, 30),
          fechaHoraFin: DateTime(2026, 5, 1, 15, 30),
        );

        expect(
          () => repository.update(reprogramado),
          throwsA(isA<TurnoOverlapException>()),
        );

        // T1 conserva su horario original sin modificar
        final result = await repository.getById(t1.id);
        expect(result!.fechaHoraInicio, DateTime(2026, 5, 1, 10));
        expect(result.fechaHoraFin, DateTime(2026, 5, 1, 11));
      },
    );
  });

  group('TurnosRepositoryImpl.getTurnosByRangoFecha', () {
    test('devuelve los turnos cuya franja intersecta el rango consultado', () async {
      final dentro = crearTurno(
        veterinarioId: 'v1',
        inicio: DateTime(2026, 5, 1, 10),
        fin: DateTime(2026, 5, 1, 11),
      );
      final fuera = crearTurno(
        veterinarioId: 'v1',
        inicio: DateTime(2026, 5, 2, 10),
        fin: DateTime(2026, 5, 2, 11),
      );
      await repository.create(dentro);
      await repository.create(fuera);

      final result = await repository.getTurnosByRangoFecha(
        DateTime(2026, 5, 1),
        DateTime(2026, 5, 1, 23, 59),
      );

      expect(result.map((t) => t.id), contains(dentro.id));
      expect(result.map((t) => t.id), isNot(contains(fuera.id)));
    });

    test('devuelve lista vacía si ningún turno intersecta el rango', () async {
      final result = await repository.getTurnosByRangoFecha(
        DateTime(2026, 5, 1),
        DateTime(2026, 5, 1, 23, 59),
      );
      expect(result, isEmpty);
    });
  });

  group('TurnosRepositoryImpl.getTurnosByVeterinario / getTurnosByMascotaId', () {
    test('getTurnosByVeterinario devuelve solo los turnos de ese veterinario', () async {
      final deV1 = crearTurno(
        veterinarioId: 'v1',
        inicio: DateTime(2026, 5, 1, 10),
        fin: DateTime(2026, 5, 1, 11),
      );
      final deV2 = crearTurno(
        veterinarioId: 'v2',
        inicio: DateTime(2026, 5, 1, 10),
        fin: DateTime(2026, 5, 1, 11),
      );
      await repository.create(deV1);
      await repository.create(deV2);

      final result = await repository.getTurnosByVeterinario('v1');

      expect(result.map((t) => t.id), [deV1.id]);
    });

    test('getTurnosByMascotaId devuelve solo los turnos de esa mascota', () async {
      final deM1 = crearTurno(
        veterinarioId: 'v1',
        mascotaId: 'm1',
        inicio: DateTime(2026, 5, 1, 10),
        fin: DateTime(2026, 5, 1, 11),
      );
      final deM2 = crearTurno(
        veterinarioId: 'v1',
        mascotaId: 'm2',
        inicio: DateTime(2026, 5, 1, 14),
        fin: DateTime(2026, 5, 1, 15),
      );
      await repository.create(deM1);
      await repository.create(deM2);

      final result = await repository.getTurnosByMascotaId('m1');

      expect(result.map((t) => t.id), [deM1.id]);
    });
  });
}
