import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/usuarios/data/models/usuario_collection.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/infrastructure/persistence/usuarios_dao.dart';

void main() {
  late Box<UsuarioCollection> box;
  late UsuariosDao dao;
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_usuarios_dao_test_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(UsuarioCollectionAdapter());
  });

  setUp(() async {
    box = await Hive.openBox<UsuarioCollection>(
      'test_usuarios_${DateTime.now().microsecondsSinceEpoch}',
    );
    dao = UsuariosDao(box);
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
      debugPrint('Warning: no se pudo borrar tempDir (no crítico): $e');
    }
  });

  UsuarioCollection buildUsuario({
    required String id,
    String nombre = 'Ana',
    String email = 'ana@vet.com',
    RolUsuario rol = RolUsuario.recepcionista,
    bool activo = true,
    DateTime? fechaBaja,
  }) {
    return UsuarioCollection(
      id: id,
      nombre: nombre,
      email: email,
      rol: rol.name,
      salt: 'salt-$id',
      passwordHash: 'hash-$id',
      activo: activo,
      fechaAlta: DateTime(2024, 1, 1),
      fechaBaja: fechaBaja,
    );
  }

  group('UsuariosDao.hayUsuarios', () {
    test('es false con la caja vacía', () {
      expect(dao.hayUsuarios, isFalse);
    });

    test('es true luego de guardar un usuario', () async {
      await dao.save(buildUsuario(id: 'u1'));

      expect(dao.hayUsuarios, isTrue);
    });
  });

  group('UsuariosDao.save / getById', () {
    test('guarda y recupera un usuario por id', () async {
      await dao.save(
        buildUsuario(id: 'u1', nombre: 'Ana', email: 'ana@vet.com'),
      );

      final retrieved = dao.getById('u1');

      expect(retrieved, isNotNull);
      expect(retrieved!.nombre, 'Ana');
      expect(retrieved.email, 'ana@vet.com');
      expect(retrieved.rol, 'recepcionista');
      expect(retrieved.activo, isTrue);
    });

    test('getById devuelve null si no existe', () {
      expect(dao.getById('no-existe'), isNull);
    });

    test('save actualiza un registro existente', () async {
      await dao.save(buildUsuario(id: 'u1', nombre: 'Ana'));
      await dao.save(buildUsuario(id: 'u1', nombre: 'Ana Actualizada'));

      expect(dao.getById('u1')!.nombre, 'Ana Actualizada');
      expect(dao.getAll(), hasLength(1));
    });
  });

  group('UsuariosDao.getByEmail', () {
    test('encuentra ignorando mayúsculas y espacios', () async {
      await dao.save(buildUsuario(id: 'u1', email: 'ana@vet.com'));

      expect(dao.getByEmail('  ANA@VET.COM '), isNotNull);
      expect(dao.getByEmail('ana@vet.com')!.id, 'u1');
    });

    test('devuelve null si el email no existe', () {
      expect(dao.getByEmail('nadie@vet.com'), isNull);
    });
  });

  group('UsuariosDao.getAll', () {
    test('incluye activos e inactivos', () async {
      await dao.save(buildUsuario(id: 'u1', activo: true));
      await dao.save(
        buildUsuario(
          id: 'u2',
          activo: false,
          fechaBaja: DateTime(2024, 2, 1),
        ),
      );

      expect(dao.getAll().map((u) => u.id), containsAll(['u1', 'u2']));
    });
  });

  group('UsuariosDao.darDeBaja', () {
    test('marca activo=false y setea fechaBaja sin borrar el registro',
        () async {
      await dao.save(buildUsuario(id: 'u1'));

      await dao.darDeBaja('u1');

      final retrieved = dao.getById('u1');
      expect(retrieved, isNotNull);
      expect(retrieved!.activo, isFalse);
      expect(retrieved.fechaBaja, isNotNull);
    });

    test('no falla si el id no existe', () async {
      await dao.darDeBaja('no-existe');

      expect(dao.getAll(), isEmpty);
    });
  });

  group('UsuariosDao.contarActivosPorRol', () {
    test('cuenta solo usuarios activos del rol indicado', () async {
      await dao.save(
        buildUsuario(id: 'a1', rol: RolUsuario.administrador, activo: true),
      );
      await dao.save(
        buildUsuario(id: 'a2', rol: RolUsuario.administrador, activo: false),
      );
      await dao.save(
        buildUsuario(id: 'v1', rol: RolUsuario.veterinario, activo: true),
      );

      expect(dao.contarActivosPorRol(RolUsuario.administrador), 1);
      expect(dao.contarActivosPorRol(RolUsuario.veterinario), 1);
      expect(dao.contarActivosPorRol(RolUsuario.recepcionista), 0);
    });
  });
}
