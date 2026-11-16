import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/crear_usuario_usecase.dart';

import '../../../../helpers/usuarios_test_helpers.dart';

void main() {
  late FakeUsuariosRepository repository;
  late CrearUsuarioUseCase useCase;

  setUp(() {
    repository = FakeUsuariosRepository();
    useCase = CrearUsuarioUseCase(repository, testHasher);
  });

  group('CrearUsuarioUseCase - REQ-081/082', () {
    test('crea usuario con email normalizado y hash', () async {
      final usuario = await useCase(
        nombre: ' Ana ',
        email: '  ANA@VET.COM ',
        password: testPassword,
        rol: RolUsuario.recepcionista,
      );

      expect(usuario.nombre, 'Ana');
      expect(usuario.email, 'ana@vet.com');
      expect(usuario.rol, RolUsuario.recepcionista);
      expect(usuario.activo, isTrue);
      expect(usuario.passwordHash, isNot(contains(testPassword)));
      expect(
        testHasher.verificar(testPassword, usuario.salt, usuario.passwordHash),
        isTrue,
      );
      expect(repository.saveCount, 1);
    });

    test('rechaza email duplicado ignorando mayǧsculas', () async {
      repository = FakeUsuariosRepository(
        usuarios: [buildUsuario(email: 'ana@vet.com')],
      );
      useCase = CrearUsuarioUseCase(repository, testHasher);

      await expectLater(
        useCase(
          nombre: 'Otra',
          email: 'ANA@vet.com',
          password: testPassword,
          rol: RolUsuario.veterinario,
        ),
        throwsA(isA<EmailDuplicadoException>()),
      );
      expect(repository.saveCount, 0);
    });

    test('rechaza contrase��a corta', () async {
      await expectLater(
        useCase(
          nombre: 'Ana',
          email: 'ana@vet.com',
          password: '12345',
          rol: RolUsuario.veterinario,
        ),
        throwsA(
          isA<UsuarioValidationException>().having(
            (e) => e.message,
            'message',
            'La contrase��a debe tener al menos 8 caracteres',
          ),
        ),
      );
    });

    test('rechaza nombre vac��o y email invǭlido', () async {
      await expectLater(
        useCase(
          nombre: '  ',
          email: 'ana@vet.com',
          password: testPassword,
          rol: RolUsuario.veterinario,
        ),
        throwsA(isA<UsuarioValidationException>()),
      );
      await expectLater(
        useCase(
          nombre: 'Ana',
          email: 'sin-arroba',
          password: testPassword,
          rol: RolUsuario.veterinario,
        ),
        throwsA(
          isA<UsuarioValidationException>().having(
            (e) => e.message,
            'message',
            'El email no es vǭlido',
          ),
        ),
      );
    });
  });
}
