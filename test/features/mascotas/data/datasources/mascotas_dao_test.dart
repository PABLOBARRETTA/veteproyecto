import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/mascotas/data/datasources/mascotas_dao.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/data/models/mascotas_table.dart';

MascotaCollection buildMascota({
  required String id,
  required String nombre,
  String propietarioId = 'prop1',
  bool estado = true,
  DateTime? fechaBaja,
}) {
  return MascotaCollection(
    id: id,
    nombre: nombre,
    especie: Especie.perro,
    sexo: Sexo.macho,
    propietarioId: propietarioId,
    estado: estado,
    fechaBaja: fechaBaja,
  );
}

void main() {
  late MascotasDao dao;
  late Directory testDirectory;
  late Box box;

  setUpAll(() async {
    testDirectory = Directory.systemTemp.createTempSync('hive_test_');
    Hive.init(testDirectory.path);
    box = await Hive.openBox('mascotas');
  });

  setUp(() async {
    dao = MascotasDao();
    await box.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    if (testDirectory.existsSync()) {
      testDirectory.deleteSync(recursive: true);
    }
  });

  group('MascotasDao - CRUD base', () {
    test('insertMascota persiste y getMascotaById recupera', () async {
      final mascota = buildMascota(id: '1', nombre: 'Firulais');

      final inserted = await dao.insertMascota(mascota);
      final found = await dao.getMascotaById('1');

      expect(inserted.id, '1');
      expect(found, isNotNull);
      expect(found!.nombre, 'Firulais');
      expect(found.estado, isTrue);
    });

    test('getMascotaById retorna null si no existe', () async {
      final found = await dao.getMascotaById('inexistente');

      expect(found, isNull);
    });

    test('getAllActiveMascotas excluye inactivas y ordena por nombre', () async {
      await dao.insertMascota(buildMascota(id: '1', nombre: 'Zeta'));
      await dao.insertMascota(buildMascota(id: '2', nombre: 'Alfa'));
      await dao.insertMascota(
        buildMascota(
          id: '3',
          nombre: 'Beta',
          estado: false,
          fechaBaja: DateTime(2024, 1, 1),
        ),
      );

      final result = await dao.getAllActiveMascotas();

      expect(result.map((m) => m.nombre).toList(), ['Alfa', 'Zeta']);
    });

    test('getMascotasByPropietario solo devuelve activas del propietario',
        () async {
      await dao.insertMascota(buildMascota(id: '1', nombre: 'Firulais'));
      await dao.insertMascota(
        buildMascota(id: '2', nombre: 'Michi', propietarioId: 'prop2'),
      );
      await dao.insertMascota(
        buildMascota(
          id: '3',
          nombre: 'Pelusa',
          estado: false,
          fechaBaja: DateTime(2024, 1, 1),
        ),
      );

      final result = await dao.getMascotasByPropietario('prop1');

      expect(result, hasLength(1));
      expect(result.single.nombre, 'Firulais');
    });

    test('countActiveMascotas cuenta solo activas', () async {
      await dao.insertMascota(buildMascota(id: '1', nombre: 'Firulais'));
      await dao.insertMascota(buildMascota(id: '2', nombre: 'Michi'));
      await dao.insertMascota(
        buildMascota(
          id: '3',
          nombre: 'Pelusa',
          estado: false,
          fechaBaja: DateTime(2024, 1, 1),
        ),
      );

      expect(await dao.countActiveMascotas(), 2);
    });
  });

  group('MascotasDao - soft delete y reactivación', () {
    test('softDeleteMascota marca estado false y fechaBaja', () async {
      await dao.insertMascota(buildMascota(id: '1', nombre: 'Firulais'));

      final deleted = await dao.softDeleteMascota('1');
      final stored = await dao.getMascotaById('1');

      expect(deleted, isTrue);
      expect(stored!.estado, isFalse);
      expect(stored.fechaBaja, isNotNull);
    });

    test('softDeleteMascota retorna false si no existe', () async {
      expect(await dao.softDeleteMascota('inexistente'), isFalse);
    });

    test('reactivateMascota marca estado true y limpia fechaBaja (REQ-009)',
        () async {
      await dao.insertMascota(
        buildMascota(
          id: '1',
          nombre: 'Firulais',
          estado: false,
          fechaBaja: DateTime(2024, 1, 1),
        ),
      );

      final reactivated = await dao.reactivateMascota('1');
      final stored = await dao.getMascotaById('1');

      expect(reactivated, isTrue);
      expect(stored!.estado, isTrue);
      expect(stored.fechaBaja, isNull);
    });

    test('reactivateMascota retorna false si no existe (REQ-009)', () async {
      expect(await dao.reactivateMascota('inexistente'), isFalse);
    });

    test('mascota reactivada vuelve a getAllActiveMascotas (REQ-009)',
        () async {
      await dao.insertMascota(
        buildMascota(
          id: '1',
          nombre: 'Firulais',
          estado: false,
          fechaBaja: DateTime(2024, 1, 1),
        ),
      );

      await dao.reactivateMascota('1');
      final result = await dao.getAllActiveMascotas();

      expect(result, hasLength(1));
      expect(result.single.id, '1');
    });
  });

  group('MascotasDao - getAllMascotas (REQ-007/REQ-008)', () {
    test('devuelve activas e inactivas ordenadas por nombre', () async {
      await dao.insertMascota(buildMascota(id: '1', nombre: 'Zeta'));
      await dao.insertMascota(
        buildMascota(
          id: '2',
          nombre: 'Alfa',
          estado: false,
          fechaBaja: DateTime(2024, 1, 1),
        ),
      );
      await dao.insertMascota(buildMascota(id: '3', nombre: 'Beta'));

      final result = await dao.getAllMascotas();

      expect(result, hasLength(3));
      expect(result.map((m) => m.nombre).toList(), ['Alfa', 'Beta', 'Zeta']);
      expect(result.firstWhere((m) => m.id == '2').estado, isFalse);
    });

    test('devuelve lista vacía cuando no hay mascotas', () async {
      final result = await dao.getAllMascotas();

      expect(result, isEmpty);
    });
  });

  group('MascotasDao - getMascotasByPropietarioId', () {
    test('Returns 2 mascotas for propietario with 2 pets', () async {
      await box.put('1', buildMascota(id: '1', nombre: 'Firulais').toMap());
      await box.put('2', buildMascota(id: '2', nombre: 'Michi').toMap());
      await box.put(
        '3',
        buildMascota(id: '3', nombre: 'Rex', propietarioId: 'prop2').toMap(),
      );

      final result = await dao.getMascotasByPropietarioId('prop1');

      expect(result, hasLength(2));
      expect(result[0].nombre, anyOf('Firulais', 'Michi'));
      expect(result[1].nombre, anyOf('Firulais', 'Michi'));
      expect(result.every((m) => m.propietarioId == 'prop1'), isTrue);
    });

    test('Returns empty list for propietario without pets', () async {
      await box.put('1', buildMascota(id: '1', nombre: 'Firulais').toMap());

      final result = await dao.getMascotasByPropietarioId('prop2');

      expect(result, isEmpty);
    });

    test('Filters correctly by propietarioId including inactive mascotas',
        () async {
      await box.put('1', buildMascota(id: '1', nombre: 'Firulais').toMap());
      await box.put(
        '2',
        buildMascota(id: '2', nombre: 'Michi', propietarioId: 'prop2').toMap(),
      );
      await box.put(
        '3',
        buildMascota(
          id: '3',
          nombre: 'Pelusa',
          estado: false,
          fechaBaja: DateTime(2024, 1, 1),
        ).toMap(),
      );
      await box.put('4', buildMascota(id: '4', nombre: 'Bobby').toMap());

      final result = await dao.getMascotasByPropietarioId('prop1');

      expect(result, hasLength(3));
      expect(result.every((m) => m.propietarioId == 'prop1'), isTrue);

      final inactiveMascota = result.firstWhere((m) => m.id == '3');
      expect(inactiveMascota.nombre, 'Pelusa');
      expect(inactiveMascota.estado, isFalse);
    });
  });
}
