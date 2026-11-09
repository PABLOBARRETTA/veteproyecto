import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/turnos/data/models/lista_espera_entry_collection.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/infrastructure/persistence/lista_espera_dao.dart';

void main() {
  late Box<ListaEsperaEntryCollection> box;
  late ListaEsperaDao dao;
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_lista_espera_dao_test_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(ListaEsperaEntryCollectionAdapter());
  });

  setUp(() async {
    box = await Hive.openBox<ListaEsperaEntryCollection>(
      'test_lista_espera_${DateTime.now().microsecondsSinceEpoch}',
    );
    dao = ListaEsperaDao(box);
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

  ListaEsperaEntryCollection buildEntry({
    required String id,
    String mascotaId = 'm1',
    String? veterinarioId,
    String motivo = 'Control',
    required DateTime fechaSolicitud,
    ListaEsperaEstado estado = ListaEsperaEstado.esperando,
    String? observaciones,
  }) {
    return ListaEsperaEntryCollection(
      id: id,
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      motivo: motivo,
      fechaSolicitud: fechaSolicitud,
      estado: estado.name,
      observaciones: observaciones,
    );
  }

  group('ListaEsperaDao.create / getById', () {
    test('crea una entrada y la recupera por id', () async {
      final entry = buildEntry(id: 'l1', fechaSolicitud: DateTime(2026, 9, 1));

      await dao.create(entry);
      final retrieved = dao.getById('l1');

      expect(retrieved, isNotNull);
      expect(retrieved!.id, 'l1');
      expect(retrieved.estado, 'esperando');
    });

    test('getById devuelve null si no existe', () {
      expect(dao.getById('no-existe'), isNull);
    });
  });

  group('ListaEsperaDao.getCandidatos', () {
    test(
      'devuelve solo entradas en estado esperando, orden FIFO por fechaSolicitud ASC',
      () async {
        await dao.create(buildEntry(id: 'l2', fechaSolicitud: DateTime(2026, 9, 2)));
        await dao.create(buildEntry(id: 'l1', fechaSolicitud: DateTime(2026, 9, 1)));
        await dao.create(
          buildEntry(
            id: 'l3',
            fechaSolicitud: DateTime(2026, 9, 3),
            estado: ListaEsperaEstado.cancelada,
          ),
        );

        final result = dao.getCandidatos();

        expect(result.map((e) => e.id).toList(), ['l1', 'l2']);
      },
    );

    test(
      'veterinarioId filtra por ese veterinario + entries sin preferencia (null)',
      () async {
        await dao.create(
          buildEntry(id: 'l1', veterinarioId: 'v1', fechaSolicitud: DateTime(2026, 9, 1)),
        );
        await dao.create(
          buildEntry(id: 'l2', veterinarioId: 'v2', fechaSolicitud: DateTime(2026, 9, 2)),
        );
        await dao.create(
          buildEntry(id: 'l3', fechaSolicitud: DateTime(2026, 9, 3)),
        );

        final result = dao.getCandidatos(veterinarioId: 'v1');

        expect(result.map((e) => e.id).toList(), ['l1', 'l3']);
      },
    );

    test('veterinarioId null devuelve todas las que esperan sin filtrar', () async {
      await dao.create(
        buildEntry(id: 'l1', veterinarioId: 'v1', fechaSolicitud: DateTime(2026, 9, 1)),
      );
      await dao.create(
        buildEntry(id: 'l2', veterinarioId: 'v2', fechaSolicitud: DateTime(2026, 9, 2)),
      );

      final result = dao.getCandidatos();

      expect(result.map((e) => e.id).toList(), ['l1', 'l2']);
    });
  });

  group('ListaEsperaDao.marcarPromovida', () {
    test('cambia el estado a promovida', () async {
      await dao.create(buildEntry(id: 'l1', fechaSolicitud: DateTime(2026, 9, 1)));

      await dao.marcarPromovida('l1');

      final retrieved = dao.getById('l1');
      expect(retrieved!.estado, 'promovida');
    });

    test('la entrada promovida ya no aparece en getCandidatos', () async {
      await dao.create(buildEntry(id: 'l1', fechaSolicitud: DateTime(2026, 9, 1)));

      await dao.marcarPromovida('l1');

      expect(dao.getCandidatos().map((e) => e.id), isNot(contains('l1')));
    });

    test('lanza ListaEsperaEntryNotFoundException si el id no existe', () async {
      expect(
        () => dao.marcarPromovida('no-existe'),
        throwsA(isA<ListaEsperaEntryNotFoundException>()),
      );
    });
  });

  group('ListaEsperaDao.cancelar', () {
    test('cambia el estado a cancelada', () async {
      await dao.create(buildEntry(id: 'l1', fechaSolicitud: DateTime(2026, 9, 1)));

      await dao.cancelar('l1');

      final retrieved = dao.getById('l1');
      expect(retrieved!.estado, 'cancelada');
    });

    test('la entrada cancelada ya no aparece en getCandidatos', () async {
      await dao.create(buildEntry(id: 'l1', fechaSolicitud: DateTime(2026, 9, 1)));

      await dao.cancelar('l1');

      expect(dao.getCandidatos().map((e) => e.id), isNot(contains('l1')));
    });

    test('lanza ListaEsperaEntryNotFoundException si el id no existe', () async {
      expect(
        () => dao.cancelar('no-existe'),
        throwsA(isA<ListaEsperaEntryNotFoundException>()),
      );
    });
  });
}
