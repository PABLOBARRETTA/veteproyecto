import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/bootstrap_admin_usecase.dart';

import '../../../../helpers/usuarios_test_helpers.dart';

void main() {
  group('BootstrapAdminUseCase - REQ-063', () {
    test('con la base vacía crea un Administrador activo', () async {
      final repository = FakeUsuariosRepository();
      final useCase = BootstrapAdminUseCase(repository, testHasher);

      final admin = await useCase(
        nombre: 'Ana Admin',
        email: '  ADMIN@VET.COM ',
        password: testPassword,
      );

      expect(admin.rol, RolUsuario.administrador);
      expect(admin.activo, isTrue);
      expect(admin.nombre, 'Ana Admin');
      expect(admin.email, 'admin@vet.com');
      expect(admin.id, isNotEmpty);
      expect(repository.hayUsuarios, isTrue);
      expect(repository.saveCount, 1);
    });

    test('persiste salt y hash, nunca la contraseña en claro', () async {
      final repository = FakeUsuariosRepository();
      final useCase = BootstrapAdminUseCase(repository, testHasher);

      final admin = await useCase(
        nombre: 'Ana',
        email: 'ana@vet.com',
        password: testPassword,
      );

      expect(admin.salt, isNotEmpty);
      expect(admin.passwordHash, isNotEmpty);
      expect(admin.passwordHash, isNot(contains(testPassword)));
      expect(
        testHasher.verificar(testPassword, admin.salt, admin.passwordHash),
        isTrue,
      );
    });

    test('rechaza el bootstrap si ya existe al menos un usuario', () async {
      final repository = FakeUsuariosRepository(
        usuarios: [buildUsuario(email: 'existente@vet.com')],
      );
      final useCase = BootstrapAdminUseCase(repository, testHasher);

      await expectLater(
        useCase(
          nombre: 'Otro',
          email: 'otro@vet.com',
          password: testPassword,
        ),
        throwsA(
          isA<UsuarioValidationException>().having(
            (e) => e.message,
            'message',
            'La configuración inicial ya fue completada',
          ),
        ),
      );
      expect(repository.saveCount, 0);
    });

    test('exige contraseña de al menos 8 caracteres', () async {
      final repository = FakeUsuariosRepository();
      final useCase = BootstrapAdminUseCase(repository, testHasher);

      await expectLater(
        useCase(nombre: 'Ana', email: 'ana@vet.com', password: '12345'),
        throwsA(
          isA<UsuarioValidationException>().having(
            (e) => e.message,
            'message',
            'La contraseña debe tener al menos 8 caracteres',
          ),
        ),
      );
      expect(repository.hayUsuarios, isFalse);
    });

    test('exige nombre obligatorio', () async {
      final repository = FakeUsuariosRepository();
      final useCase = BootstrapAdminUseCase(repository, testHasher);

      await expectLater(
        useCase(nombre: '   ', email: 'ana@vet.com', password: testPassword),
        throwsA(
          isA<UsuarioValidationException>().having(
            (e) => e.message,
            'message',
            'El nombre es obligatorio',
          ),
        ),
      );
    });

    test('exige email obligatorio y con formato válido', () async {
      final repository = FakeUsuariosRepository();
      final useCase = BootstrapAdminUseCase(repository, testHasher);

      await expectLater(
        useCase(nombre: 'Ana', email: '  ', password: testPassword),
        throwsA(
          isA<UsuarioValidationException>().having(
            (e) => e.message,
            'message',
            'El email es obligatorio',
          ),
        ),
      );

      await expectLater(
        useCase(nombre: 'Ana', email: 'sin-arroba', password: testPassword),
        throwsA(
          isA<UsuarioValidationException>().having(
            (e) => e.message,
            'message',
            'El email no es válido',
          ),
        ),
      );
    });
  });
}
