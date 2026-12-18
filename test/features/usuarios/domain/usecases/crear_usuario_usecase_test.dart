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
    useCase = CrearUsuarioUseCase(repository);
  });

  group('CrearUsuarioUseCase - REQ-081/082', () {
    test('crea usuario con email normalizado', () async {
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
      expect(repository.createCount, 1);
      expect(repository.aprovisionarCount, 0);
    });

    test('aprovisiona perfil veterinario al crear un usuario Veterinario',
        () async {
      final usuario = await useCase(
        nombre: 'Dra. Ana',
        email: 'ana@vet.com',
        password: testPassword,
        rol: RolUsuario.veterinario,
      );

      expect(repository.aprovisionarCount, 1);
      expect(repository.lastAprovisionarUsuarioId, usuario.id);
      expect(repository.lastAprovisionarNombre, 'Dra. Ana');
      expect(repository.lastAprovisionarEmail, 'ana@vet.com');
      expect(repository.lastAprovisionarActivo, isTrue);
    });

    test('rechaza email duplicado ignorando mayúsculas', () async {
      repository = FakeUsuariosRepository(
        usuarios: [buildUsuario(email: 'ana@vet.com')],
      );
      useCase = CrearUsuarioUseCase(repository);

      await expectLater(
        useCase(
          nombre: 'Otra',
          email: 'ANA@vet.com',
          password: testPassword,
          rol: RolUsuario.veterinario,
        ),
        throwsA(isA<EmailDuplicadoException>()),
      );
      expect(repository.createCount, 0);
    });

    test('rechaza contraseña corta', () async {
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
            'La contraseña debe tener al menos 8 caracteres',
          ),
        ),
      );
    });

    test('rechaza nombre vacío y email inválido', () async {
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
            'El email no es válido',
          ),
        ),
      );
    });
  });
}
