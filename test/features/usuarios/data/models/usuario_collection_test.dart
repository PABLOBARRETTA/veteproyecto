import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/data/models/usuario_collection.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

void main() {
  Usuario buildUsuario({
    String id = 'user-1',
    String nombre = 'Ana',
    String email = 'ana@vet.com',
    RolUsuario rol = RolUsuario.veterinario,
    bool activo = true,
    DateTime? fechaBaja,
  }) {
    return Usuario(
      id: id,
      nombre: nombre,
      email: email,
      rol: rol,
      salt: 'salt-1',
      passwordHash: 'hash-1',
      activo: activo,
      fechaAlta: DateTime(2024, 1, 1),
      fechaBaja: fechaBaja,
    );
  }

  group('UsuarioCollection.fromEntity / toEntity', () {
    test('round-trip conserva todos los campos', () {
      final entity = buildUsuario(
        activo: false,
        fechaBaja: DateTime(2024, 6, 1),
      );

      final collection = UsuarioCollection.fromEntity(entity);

      expect(collection.id, entity.id);
      expect(collection.nombre, entity.nombre);
      expect(collection.email, entity.email);
      expect(collection.rol, 'veterinario');
      expect(collection.salt, entity.salt);
      expect(collection.passwordHash, entity.passwordHash);
      expect(collection.activo, entity.activo);
      expect(collection.fechaAlta, entity.fechaAlta);
      expect(collection.fechaBaja, entity.fechaBaja);
      expect(collection.toEntity(), entity);
    });

    test('guarda el rol como String', () {
      final collection = UsuarioCollection.fromEntity(
        buildUsuario(rol: RolUsuario.administrador),
      );

      expect(collection.rol, 'administrador');
    });

    test('normaliza el email a minúsculas y sin espacios', () {
      final collection = UsuarioCollection.fromEntity(
        buildUsuario(email: '  ANA@Vet.COM '),
      );

      expect(collection.email, 'ana@vet.com');
    });
  });

  group('UsuarioCollection.toEntity', () {
    test('rol desconocido cae a recepcionista (mínimo privilegio)', () {
      final collection = UsuarioCollection(
        id: 'user-1',
        nombre: 'Ana',
        email: 'ana@vet.com',
        rol: 'superadmin',
        salt: 'salt-1',
        passwordHash: 'hash-1',
        activo: true,
        fechaAlta: DateTime(2024, 1, 1),
      );

      expect(collection.toEntity().rol, RolUsuario.recepcionista);
    });
  });

  group('UsuarioCollection.copyWith', () {
    test('reemplaza solo los campos indicados y normaliza el email', () {
      final original = UsuarioCollection.fromEntity(buildUsuario());

      final actualizado = original.copyWith(
        nombre: 'Ana María',
        email: '  OTRA@Vet.COM ',
        activo: false,
      );

      expect(actualizado.id, original.id);
      expect(actualizado.nombre, 'Ana María');
      expect(actualizado.email, 'otra@vet.com');
      expect(actualizado.rol, original.rol);
      expect(actualizado.activo, isFalse);
      expect(actualizado.fechaAlta, original.fechaAlta);
    });
  });
}
