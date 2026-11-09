import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/turnos/data/models/veterinario_collection.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/infrastructure/persistence/veterinarios_dao.dart';
import 'package:veteproyecto/features/turnos/infrastructure/repositories/veterinarios_repository_impl.dart';

void main() {
  late Box<VeterinarioCollection> box;
  late VeterinariosDao dao;
  late VeterinariosRepositoryImpl repository;
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'hive_veterinarios_repo_test_',
    );
    Hive.init(tempDir.path);
    Hive.registerAdapter(VeterinarioCollectionAdapter());
  });

  setUp(() async {
    box = await Hive.openBox<VeterinarioCollection>(
      'test_veterinarios_repo_${DateTime.now().microsecondsSinceEpoch}',
    );
    dao = VeterinariosDao(box);
    repository = VeterinariosRepositoryImpl(dao);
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

  group('VeterinariosRepositoryImpl.create / getById', () {
    test('crea un veterinario y lo recupera convertido a entity', () async {
      final vet = Veterinario.create(
        nombre: 'Dra. Gómez',
        especialidad: 'Cirugía',
      );

      await repository.create(vet);
      final result = await repository.getById(vet.id);

      expect(result, isNotNull);
      expect(result, isA<Veterinario>());
      expect(result!.id, vet.id);
      expect(result.nombre, 'Dra. Gómez');
      expect(result.especialidad, 'Cirugía');
      expect(result.activo, isTrue);

      // Confirma delegación real al DAO (no solo almacenamiento en memoria del test)
      final rawCollection = dao.getById(vet.id);
      expect(rawCollection, isNotNull);
      expect(rawCollection!.nombre, 'Dra. Gómez');
    });

    test('getById devuelve null si no existe', () async {
      final result = await repository.getById('no-existe');
      expect(result, isNull);
    });
  });

  group('VeterinariosRepositoryImpl.getAll', () {
    test('soloActivos=true (default) excluye inactivos', () async {
      final activo = Veterinario.create(nombre: 'Dr. Activo');
      await repository.create(activo);
      await dao.create(
        VeterinarioCollection(
          id: 'v-inactivo',
          nombre: 'Dr. Inactivo',
          activo: false,
          fechaAlta: DateTime(2026, 1, 1),
          fechaBaja: DateTime(2026, 2, 1),
        ),
      );

      final result = await repository.getAll();

      expect(result.map((v) => v.id), contains(activo.id));
      expect(result.map((v) => v.id), isNot(contains('v-inactivo')));
    });

    test('soloActivos=false incluye inactivos', () async {
      await dao.create(
        VeterinarioCollection(
          id: 'v-inactivo',
          nombre: 'Dr. Inactivo',
          activo: false,
          fechaAlta: DateTime(2026, 1, 1),
          fechaBaja: DateTime(2026, 2, 1),
        ),
      );

      final result = await repository.getAll(soloActivos: false);

      expect(result.map((v) => v.id), contains('v-inactivo'));
    });
  });

  group('VeterinariosRepositoryImpl.update', () {
    test('actualiza y persiste cambios vía DAO', () async {
      final vet = Veterinario.create(nombre: 'Dra. Pérez');
      await repository.create(vet);

      final actualizado = vet.copyWith(
        nombre: 'Dra. Pérez González',
        especialidad: 'Dermatología',
      );
      await repository.update(actualizado);

      final result = await repository.getById(vet.id);
      expect(result!.nombre, 'Dra. Pérez González');
      expect(result.especialidad, 'Dermatología');
    });
  });

  group('VeterinariosRepositoryImpl.deactivate', () {
    test(
      'baja lógica: activo=false, fechaBaja seteada, no hard-delete',
      () async {
        final vet = Veterinario.create(nombre: 'Dra. Pérez');
        await repository.create(vet);

        await repository.deactivate(vet.id);

        final result = await repository.getAll(soloActivos: false);
        final actualizado = result.firstWhere((v) => v.id == vet.id);
        expect(actualizado.activo, isFalse);
        expect(actualizado.fechaBaja, isNotNull);
      },
    );

    test('lanza VeterinarioNotFoundException si el id no existe', () async {
      expect(
        () => repository.deactivate('no-existe'),
        throwsA(isA<VeterinarioNotFoundException>()),
      );
    });
  });
}
