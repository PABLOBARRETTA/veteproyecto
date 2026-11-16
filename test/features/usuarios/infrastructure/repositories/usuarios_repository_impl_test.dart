import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/usuarios/data/models/usuario_collection.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/infrastructure/persistence/usuarios_dao.dart';
import 'package:veteproyecto/features/usuarios/infrastructure/repositories/usuarios_repository_impl.dart';

void main() {
  late Box<UsuarioCollection> box;
  late UsuariosRepositoryImpl repository;
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_usuarios_repo_test_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(UsuarioCollectionAdapter());
  });

  setUp(() async {
    box = await Hive.openBox<UsuarioCollection>(
      'test_usuarios_repo_${DateTime.now().microsecondsSinceEpoch}',
    );
    repository = UsuariosRepositoryImpl(UsuariosDao(box));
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

  Usuario buildUsuario({
    required String id,
    String nombre = 'Ana',
    String email = 'ana@vet.com',
    RolUsuario rol = RolUsuario.recepcionista,
    bool activo = true,
    DateTime? fechaBaja,
  }) {
    return Usuario(
      id: id,
      nombre: nombre,
      email: email,
      rol: rol,
      salt: 'salt-$id',
      passwordHash: 'hash-$id',
      activo: activo,
      fechaAlta: DateTime(2024, 1, 1),
      fechaBaja: fechaBaja,
    );
  }

  group('UsuariosRepositoryImpl.hayUsuarios', () {
    test('refleja el estado de la caja', () async {
      expect(repository.hayUsuarios, isFalse);

      await repository.save(buildUsuario(id: 'u1'));

      expect(repository.hayUsuarios, isTrue);
    });
  });

  group('UsuariosRepositoryImpl.save / getById', () {
    test('round-trip entidad → colección → entidad', () async {
      final usuario = buildUsuario(
        id: 'u1',
        nombre: 'Ana',
        email: 'ana@vet.com',
        rol: RolUsuario.veterinario,
        activo: false,
        fechaBaja: DateTime(2024, 6, 1),
      );

      await repository.save(usuario);

      expect(await repository.getById('u1'), usuario);
    });

    test('getById devuelve null si no existe', () async {
      expect(await repository.getById('nope'), isNull);
    });
  });

  group('UsuariosRepositoryImpl.getByEmail', () {
    test('normaliza el email al guardar y al consultar', () async {
      await repository.save(buildUsuario(id: 'u1', email: '  ANA@Vet.COM '));

      final encontrado = await repository.getByEmail('ana@vet.com');
      final encontradoConMayusculas = await repository.getByEmail('ANA@VET.COM');

      expect(encontrado?.id, 'u1');
      expect(encontrado?.email, 'ana@vet.com');
      expect(encontradoConMayusculas?.id, 'u1');
    });

    test('devuelve null si el email no existe', () async {
      expect(await repository.getByEmail('nadie@vet.com'), isNull);
    });
  });

  group('UsuariosRepositoryImpl.getAll', () {
    test('devuelve activos e inactivos', () async {
      await repository.save(buildUsuario(id: 'u1'));
      await repository.save(
        buildUsuario(
          id: 'u2',
          email: 'u2@vet.com',
          activo: false,
          fechaBaja: DateTime(2024, 2, 1),
        ),
      );

      final todos = await repository.getAll();

      expect(todos.map((u) => u.id), containsAll(['u1', 'u2']));
    });
  });

  group('UsuariosRepositoryImpl.darDeBaja', () {
    test('aplica baja lógica', () async {
      await repository.save(buildUsuario(id: 'u1'));

      await repository.darDeBaja('u1');

      final dadoDeBaja = await repository.getById('u1');
      expect(dadoDeBaja, isNotNull);
      expect(dadoDeBaja!.activo, isFalse);
      expect(dadoDeBaja.fechaBaja, isNotNull);
    });
  });

  group('UsuariosRepositoryImpl.contarActivosPorRol', () {
    test('cuenta solo activos del rol indicado', () async {
      await repository.save(
        buildUsuario(id: 'a1', rol: RolUsuario.administrador),
      );
      await repository.save(
        buildUsuario(
          id: 'a2',
          email: 'a2@vet.com',
          rol: RolUsuario.administrador,
          activo: false,
          fechaBaja: DateTime(2024, 2, 1),
        ),
      );

      expect(await repository.contarActivosPorRol(RolUsuario.administrador), 1);
      expect(await repository.contarActivosPorRol(RolUsuario.veterinario), 0);
    });
  });
}
