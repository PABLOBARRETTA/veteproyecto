import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/turnos/data/models/veterinario_collection.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/infrastructure/persistence/veterinarios_dao.dart';

void main() {
  late Box<VeterinarioCollection> box;
  late VeterinariosDao dao;
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_veterinarios_dao_test_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(VeterinarioCollectionAdapter());
  });

  setUp(() async {
    box = await Hive.openBox<VeterinarioCollection>(
      'test_veterinarios_${DateTime.now().microsecondsSinceEpoch}',
    );
    dao = VeterinariosDao(box);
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

  VeterinarioCollection buildVeterinario({
    required String id,
    String nombre = 'Dra. Pérez',
    String? especialidad,
    bool activo = true,
    DateTime? fechaAlta,
    DateTime? fechaBaja,
  }) {
    return VeterinarioCollection(
      id: id,
      nombre: nombre,
      especialidad: especialidad,
      activo: activo,
      fechaAlta: fechaAlta ?? DateTime(2026, 1, 1),
      fechaBaja: fechaBaja,
    );
  }

  group('VeterinariosDao.create / getById', () {
    test('crea un veterinario y lo recupera por id', () async {
      final vet = buildVeterinario(id: 'v1', nombre: 'Dra. Gómez', especialidad: 'Cirugía');

      await dao.create(vet);
      final retrieved = dao.getById('v1');

      expect(retrieved, isNotNull);
      expect(retrieved!.id, 'v1');
      expect(retrieved.nombre, 'Dra. Gómez');
      expect(retrieved.especialidad, 'Cirugía');
      expect(retrieved.activo, isTrue);
    });

    test('getById devuelve null si no existe', () {
      expect(dao.getById('no-existe'), isNull);
    });
  });

  group('VeterinariosDao.getAll', () {
    test('soloActivos=true (default) excluye inactivos', () async {
      await dao.create(buildVeterinario(id: 'v1', activo: true));
      await dao.create(
        buildVeterinario(id: 'v2', activo: false, fechaBaja: DateTime(2026, 2, 1)),
      );

      final result = dao.getAll();

      expect(result.map((v) => v.id), contains('v1'));
      expect(result.map((v) => v.id), isNot(contains('v2')));
    });

    test('soloActivos=false incluye inactivos', () async {
      await dao.create(buildVeterinario(id: 'v1', activo: true));
      await dao.create(
        buildVeterinario(id: 'v2', activo: false, fechaBaja: DateTime(2026, 2, 1)),
      );

      final result = dao.getAll(soloActivos: false);

      expect(result.map((v) => v.id), containsAll(['v1', 'v2']));
    });
  });

  group('VeterinariosDao.update', () {
    test('actualiza los campos de un veterinario existente', () async {
      await dao.create(buildVeterinario(id: 'v1', nombre: 'Dra. Gómez'));

      final actualizado = buildVeterinario(id: 'v1', nombre: 'Dra. Gómez Actualizada');
      await dao.update(actualizado);

      final retrieved = dao.getById('v1');
      expect(retrieved!.nombre, 'Dra. Gómez Actualizada');
    });
  });

  group('VeterinariosDao.deactivate', () {
    test('marca activo=false y setea fechaBaja (baja lógica)', () async {
      await dao.create(buildVeterinario(id: 'v1', activo: true));

      await dao.deactivate('v1');

      final retrieved = dao.getById('v1');
      expect(retrieved!.activo, isFalse);
      expect(retrieved.fechaBaja, isNotNull);
    });

    test('no borra el registro — es baja lógica, no hard-delete', () async {
      await dao.create(buildVeterinario(id: 'v1', activo: true));

      await dao.deactivate('v1');

      expect(dao.getById('v1'), isNotNull);
    });

    test('lanza VeterinarioNotFoundException si el id no existe', () async {
      expect(
        () => dao.deactivate('no-existe'),
        throwsA(isA<VeterinarioNotFoundException>()),
      );
    });
  });
}
