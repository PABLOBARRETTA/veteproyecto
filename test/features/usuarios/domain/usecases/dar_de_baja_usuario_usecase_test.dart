import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/dar_de_baja_usuario_usecase.dart';

import '../../../../helpers/usuarios_test_helpers.dart';

void main() {
  group('DarDeBajaUsuarioUseCase - REQ-083/084', () {
    test('realiza baja logica de usuario no admin', () async {
      final repository = FakeUsuariosRepository(
        usuarios: [
          buildUsuario(id: 'admin-1', email: 'admin@vet.com'),
          buildUsuario(
            id: 'vet-1',
            email: 'vet@vet.com',
            rol: RolUsuario.veterinario,
          ),
        ],
      );
      final useCase = DarDeBajaUsuarioUseCase(repository);

      await useCase(id: 'vet-1', usuarioActualId: 'admin-1');

      final vet = await repository.getById('vet-1');
      expect(vet!.activo, isFalse);
      expect(vet.fechaBaja, isNotNull);
    });

    test('rechaza autobaja', () async {
      final repository = FakeUsuariosRepository(
        usuarios: [buildUsuario(id: 'admin-1', email: 'admin@vet.com')],
      );
      final useCase = DarDeBajaUsuarioUseCase(repository);

      await expectLater(
        useCase(id: 'admin-1', usuarioActualId: 'admin-1'),
        throwsA(isA<AutobajaException>()),
      );
    });

    test('rechaza bajar al ultimo administrador activo', () async {
      final repository = FakeUsuariosRepository(
        usuarios: [
          buildUsuario(id: 'admin-1', email: 'admin@vet.com'),
          buildUsuario(
            id: 'vet-1',
            email: 'vet@vet.com',
            rol: RolUsuario.veterinario,
          ),
        ],
      );
      final useCase = DarDeBajaUsuarioUseCase(repository);

      await expectLater(
        useCase(id: 'admin-1', usuarioActualId: 'vet-1'),
        throwsA(isA<UltimoAdministradorException>()),
      );
    });

    test('rechaza usuario inexistente', () async {
      final repository = FakeUsuariosRepository(
        usuarios: [buildUsuario(id: 'admin-1', email: 'admin@vet.com')],
      );
      final useCase = DarDeBajaUsuarioUseCase(repository);

      await expectLater(
        useCase(id: 'nope', usuarioActualId: 'admin-1'),
        throwsA(isA<UsuarioValidationException>()),
      );
    });
  });
}
