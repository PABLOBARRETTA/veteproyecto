import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';

void main() {
  group('RolUsuario - REQ-090', () {
    test('el catálogo fijo tiene exactamente tres roles', () {
      expect(RolUsuario.values, hasLength(3));
      expect(
        RolUsuario.values.map((rol) => rol.name),
        equals(['administrador', 'veterinario', 'recepcionista']),
      );
    });

    test('cada rol expone su label para la UI', () {
      expect(RolUsuario.administrador.label, 'Administrador');
      expect(RolUsuario.veterinario.label, 'Veterinario');
      expect(RolUsuario.recepcionista.label, 'Recepcionista');
    });
  });
}
