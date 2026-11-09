import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/turnos/data/models/lista_espera_entry_collection.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/infrastructure/persistence/lista_espera_dao.dart';
import 'package:veteproyecto/features/turnos/infrastructure/repositories/lista_espera_repository_impl.dart';

void main() {
  late Box<ListaEsperaEntryCollection> box;
  late ListaEsperaDao dao;
  late ListaEsperaRepositoryImpl repository;
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'hive_lista_espera_repo_test_',
    );
    Hive.init(tempDir.path);
    Hive.registerAdapter(ListaEsperaEntryCollectionAdapter());
  });

  setUp(() async {
    box = await Hive.openBox<ListaEsperaEntryCollection>(
      'test_lista_espera_repo_${DateTime.now().microsecondsSinceEpoch}',
    );
    dao = ListaEsperaDao(box);
    repository = ListaEsperaRepositoryImpl(dao);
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

  ListaEsperaEntry buildEntry({
    required String id,
    String mascotaId = 'm1',
    String? veterinarioId,
    String motivo = 'Control',
    DateTime? fechaSolicitud,
    ListaEsperaEstado estado = ListaEsperaEstado.esperando,
    String? observaciones,
  }) {
    return ListaEsperaEntry(
      id: id,
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      motivo: motivo,
      fechaSolicitud: fechaSolicitud ?? DateTime(2026, 1, 1),
      estado: estado,
      observaciones: observaciones,
    );
  }

  group('ListaEsperaRepositoryImpl.create / getById', () {
    test('crea una entry y la recupera convertida a entity', () async {
      final entry = buildEntry(id: 'e1', motivo: 'Vacuna urgente');

      await repository.create(entry);
      final result = await repository.getById('e1');

      expect(result, isNotNull);
      expect(result, isA<ListaEsperaEntry>());
      expect(result!.id, 'e1');
      expect(result.motivo, 'Vacuna urgente');
      expect(result.estado, ListaEsperaEstado.esperando);

      // Confirma delegación real al DAO (no solo almacenamiento en memoria del test)
      final rawCollection = dao.getById('e1');
      expect(rawCollection, isNotNull);
      expect(rawCollection!.estado, ListaEsperaEstado.esperando.name);
    });

    test('getById devuelve null si no existe', () async {
      final result = await repository.getById('no-existe');
      expect(result, isNull);
    });
  });

  group('ListaEsperaRepositoryImpl.getCandidatos', () {
    test(
      'orden FIFO por fechaSolicitud, excluye estados distintos a esperando',
      () async {
        await repository.create(
          buildEntry(id: 'e2', fechaSolicitud: DateTime(2026, 1, 2)),
        );
        await repository.create(
          buildEntry(id: 'e1', fechaSolicitud: DateTime(2026, 1, 1)),
        );
        await repository.create(
          buildEntry(
            id: 'e3',
            fechaSolicitud: DateTime(2026, 1, 3),
            estado: ListaEsperaEstado.cancelada,
          ),
        );

        final result = await repository.getCandidatos();

        expect(result.map((e) => e.id).toList(), ['e1', 'e2']);
      },
    );

    test('con veterinarioId incluye match exacto y sin preferencia', () async {
      await repository.create(
        buildEntry(
          id: 'e1',
          veterinarioId: 'v1',
          fechaSolicitud: DateTime(2026, 1, 1),
        ),
      );
      await repository.create(
        buildEntry(
          id: 'e2',
          veterinarioId: null,
          fechaSolicitud: DateTime(2026, 1, 2),
        ),
      );
      await repository.create(
        buildEntry(
          id: 'e3',
          veterinarioId: 'v2',
          fechaSolicitud: DateTime(2026, 1, 3),
        ),
      );

      final result = await repository.getCandidatos(veterinarioId: 'v1');

      expect(result.map((e) => e.id).toList(), ['e1', 'e2']);
    });
  });

  group('ListaEsperaRepositoryImpl.marcarPromovida', () {
    test('cambia estado a promovida y excluye de getCandidatos', () async {
      await repository.create(buildEntry(id: 'e1'));

      await repository.marcarPromovida('e1');

      final result = await repository.getById('e1');
      expect(result!.estado, ListaEsperaEstado.promovida);
      expect(await repository.getCandidatos(), isEmpty);
    });

    test(
      'lanza ListaEsperaEntryNotFoundException si el id no existe',
      () async {
        expect(
          () => repository.marcarPromovida('no-existe'),
          throwsA(isA<ListaEsperaEntryNotFoundException>()),
        );
      },
    );
  });

  group('ListaEsperaRepositoryImpl.cancelar', () {
    test('cambia estado a cancelada y excluye de getCandidatos', () async {
      await repository.create(buildEntry(id: 'e1'));

      await repository.cancelar('e1');

      final result = await repository.getById('e1');
      expect(result!.estado, ListaEsperaEstado.cancelada);
      expect(await repository.getCandidatos(), isEmpty);
    });

    test(
      'lanza ListaEsperaEntryNotFoundException si el id no existe',
      () async {
        expect(
          () => repository.cancelar('no-existe'),
          throwsA(isA<ListaEsperaEntryNotFoundException>()),
        );
      },
    );
  });
}
