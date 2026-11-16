import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

void main() {
  Usuario buildUsuario({
    String id = 'user-1',
    String nombre = 'Ana',
    String email = 'ana@vet.com',
    RolUsuario rol = RolUsuario.recepcionista,
    String salt = 'salt-1',
    String passwordHash = 'hash-1',
    bool activo = true,
    DateTime? fechaBaja,
  }) {
    return Usuario(
      id: id,
      nombre: nombre,
      email: email,
      rol: rol,
      salt: salt,
      passwordHash: passwordHash,
      activo: activo,
      fechaAlta: DateTime(2024, 1, 1),
      fechaBaja: fechaBaja,
    );
  }

  group('Usuario', () {
    test('isActive refleja el campo activo', () {
      expect(buildUsuario(activo: true).isActive, isTrue);
      expect(buildUsuario(activo: false).isActive, isFalse);
    });

    test('copyWith reemplaza solo los campos indicados', () {
      final original = buildUsuario();
      final fechaBaja = DateTime(2024, 6, 1);

      final actualizado = original.copyWith(
        nombre: 'Ana María',
        email: 'ana.maria@vet.com',
        rol: RolUsuario.administrador,
        salt: 'salt-2',
        passwordHash: 'hash-2',
        activo: false,
        fechaBaja: fechaBaja,
      );

      expect(actualizado.nombre, 'Ana María');
      expect(actualizado.email, 'ana.maria@vet.com');
      expect(actualizado.rol, RolUsuario.administrador);
      expect(actualizado.salt, 'salt-2');
      expect(actualizado.passwordHash, 'hash-2');
      expect(actualizado.activo, isFalse);
      expect(actualizado.fechaBaja, fechaBaja);
      expect(actualizado.id, original.id);
      expect(actualizado.fechaAlta, original.fechaAlta);
    });

    test('copyWith sin argumentos conserva todos los valores', () {
      final original = buildUsuario(fechaBaja: DateTime(2024, 6, 1));

      expect(original.copyWith(), equals(original));
    });

    test('== y hashCode comparan por valor', () {
      expect(buildUsuario(), equals(buildUsuario()));
      expect(buildUsuario().hashCode, equals(buildUsuario().hashCode));
      expect(buildUsuario(), isNot(equals(buildUsuario(id: 'user-2'))));
    });

    test('toString no expone salt ni passwordHash', () {
      final usuario =
          buildUsuario(salt: 'salt-secreto', passwordHash: 'hash-secreto');
      final texto = usuario.toString();

      expect(texto, contains('Ana'));
      expect(texto, isNot(contains('salt-secreto')));
      expect(texto, isNot(contains('hash-secreto')));
    });
  });
}
