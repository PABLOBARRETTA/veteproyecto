import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/mascotas/data/datasources/propietarios_dao.dart';
import 'package:veteproyecto/features/mascotas/data/models/propietarios_table.dart';

PropietarioCollection buildPropietario({
  required String id,
  required String nombre,
  String apellido = 'Pérez',
  bool estado = true,
  DateTime? fechaBaja,
}) {
  return PropietarioCollection(
    id: id,
    nombre: nombre,
    apellido: apellido,
    telefono: '123456789',
    estado: estado,
    fechaBaja: fechaBaja,
  );
}

void main() {
  late PropietariosDao dao;
  late Directory testDirectory;
  late Box box;

  setUpAll(() async {
    testDirectory = Directory.systemTemp.createTempSync('hive_test_');
    Hive.init(testDirectory.path);
    box = await Hive.openBox('propietarios');
  });

  setUp(() async {
    dao = PropietariosDao();
    await box.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    if (testDirectory.existsSync()) {
      testDirectory.deleteSync(recursive: true);
    }
  });

  group('PropietariosDao - getAllPropietarios', () {
    test('devuelve activos e inactivos', () async {
      await dao.insertPropietario(buildPropietario(id: '1', nombre: 'Zeta'));
      await dao.insertPropietario(
        buildPropietario(
          id: '2',
          nombre: 'Alfa',
          estado: false,
          fechaBaja: DateTime(2024, 1, 1),
        ),
      );

      final result = await dao.getAllPropietarios();

      expect(result, hasLength(2));
      expect(result.firstWhere((p) => p.id == '2').estado, isFalse);
    });

    test('ordena por nombre case-insensitive', () async {
      await dao.insertPropietario(buildPropietario(id: '1', nombre: 'Zeta'));
      await dao.insertPropietario(buildPropietario(id: '2', nombre: 'alfa'));
      await dao.insertPropietario(buildPropietario(id: '3', nombre: 'Beta'));

      final result = await dao.getAllPropietarios();

      expect(result.map((p) => p.nombre).toList(), ['alfa', 'Beta', 'Zeta']);
    });

    test('devuelve lista vacía cuando no hay propietarios', () async {
      final result = await dao.getAllPropietarios();

      expect(result, isEmpty);
    });
  });

  group('PropietariosDao - reactivatePropietario', () {
    test('marca estado true y limpia fechaBaja', () async {
      await dao.insertPropietario(
        buildPropietario(
          id: '1',
          nombre: 'Juan',
          estado: false,
          fechaBaja: DateTime(2024, 1, 1),
        ),
      );

      final reactivated = await dao.reactivatePropietario('1');
      final stored = await dao.getPropietarioById('1');

      expect(reactivated, isTrue);
      expect(stored!.estado, isTrue);
      expect(stored.fechaBaja, isNull);
    });

    test('retorna false si no existe', () async {
      expect(await dao.reactivatePropietario('inexistente'), isFalse);
    });

    test('propietario reactivado vuelve a getAllActivePropietarios', () async {
      await dao.insertPropietario(
        buildPropietario(
          id: '1',
          nombre: 'Juan',
          estado: false,
          fechaBaja: DateTime(2024, 1, 1),
        ),
      );

      await dao.reactivatePropietario('1');
      final result = await dao.getAllActivePropietarios();

      expect(result, hasLength(1));
      expect(result.single.id, '1');
    });
  });
}
