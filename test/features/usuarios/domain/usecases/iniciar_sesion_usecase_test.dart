import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/iniciar_sesion_usecase.dart';

import '../../../../helpers/usuarios_test_helpers.dart';

void main() {
  group('IniciarSesionUseCase - REQ-060/REQ-084', () {
    test('con credenciales válidas devuelve el usuario', () async {
      final usuario = buildUsuario(email: 'ana@vet.com');
      final repository = FakeAuthRepository(usuario: usuario);
      final useCase = IniciarSesionUseCase(repository);

      final resultado = await useCase(
        email: 'ana@vet.com',
        password: testPassword,
      );

      expect(resultado, usuario);
      expect(repository.loginCount, 1);
    });

    test('normaliza el email antes de autenticar (espacios)', () async {
      final usuario = buildUsuario(email: 'ana@vet.com');
      final repository = FakeAuthRepository(usuario: usuario);
      final useCase = IniciarSesionUseCase(repository);

      await useCase(email: '  ana@vet.com  ', password: testPassword);

      expect(repository.lastEmail, 'ana@vet.com');
    });

    test('contraseña incorrecta lanza CredencialesInvalidasException',
        () async {
      final repository = FakeAuthRepository(usuario: buildUsuario());
      final useCase = IniciarSesionUseCase(repository);

      await expectLater(
        useCase(email: 'ana@vet.com', password: 'OtraClave123'),
        throwsA(isA<CredencialesInvalidasException>()),
      );
    });

    test('usuario inactivo lanza UsuarioInactivoException', () async {
      final repository = FakeAuthRepository(
        usuario: buildUsuario(activo: false),
        error: const UsuarioInactivoException(),
      );
      final useCase = IniciarSesionUseCase(repository);

      await expectLater(
        useCase(email: 'ana@vet.com', password: testPassword),
        throwsA(isA<UsuarioInactivoException>()),
      );
    });
  });
}
