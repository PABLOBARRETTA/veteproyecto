import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/iniciar_sesion_usecase.dart';

import '../../../../helpers/usuarios_test_helpers.dart';

void main() {
  late FakeUsuariosRepository repository;
  late IniciarSesionUseCase useCase;

  setUp(() {
    repository = FakeUsuariosRepository();
    useCase = IniciarSesionUseCase(repository, testHasher);
  });

  group('IniciarSesionUseCase - REQ-060/REQ-084', () {
    test('con credenciales válidas devuelve el usuario', () async {
      final usuario = buildUsuario(email: 'ana@vet.com');
      repository = FakeUsuariosRepository(usuarios: [usuario]);
      useCase = IniciarSesionUseCase(repository, testHasher);

      final resultado = await useCase(
        email: 'ana@vet.com',
        password: testPassword,
      );

      expect(resultado, usuario);
    });

    test('normaliza el email antes de buscar (mayúsculas y espacios)',
        () async {
      final usuario = buildUsuario(email: 'ana@vet.com');
      repository = FakeUsuariosRepository(usuarios: [usuario]);
      useCase = IniciarSesionUseCase(repository, testHasher);

      final resultado = await useCase(
        email: '  ANA@VET.COM ',
        password: testPassword,
      );

      expect(resultado.id, usuario.id);
    });

    test('email inexistente lanza CredencialesInvalidasException', () async {
      await expectLater(
        useCase(email: 'nadie@vet.com', password: testPassword),
        throwsA(isA<CredencialesInvalidasException>()),
      );
    });

    test('contraseña incorrecta lanza CredencialesInvalidasException',
        () async {
      repository = FakeUsuariosRepository(
        usuarios: [buildUsuario(email: 'ana@vet.com')],
      );
      useCase = IniciarSesionUseCase(repository, testHasher);

      await expectLater(
        useCase(email: 'ana@vet.com', password: 'OtraClave123'),
        throwsA(isA<CredencialesInvalidasException>()),
      );
    });

    test('usuario inactivo con contraseña correcta lanza '
        'UsuarioInactivoException', () async {
      repository = FakeUsuariosRepository(
        usuarios: [buildUsuario(email: 'ana@vet.com', activo: false)],
      );
      useCase = IniciarSesionUseCase(repository, testHasher);

      await expectLater(
        useCase(email: 'ana@vet.com', password: testPassword),
        throwsA(isA<UsuarioInactivoException>()),
      );
    });

    test('usuario inactivo con contraseña incorrecta no revela el estado',
        () async {
      repository = FakeUsuariosRepository(
        usuarios: [buildUsuario(email: 'ana@vet.com', activo: false)],
      );
      useCase = IniciarSesionUseCase(repository, testHasher);

      await expectLater(
        useCase(email: 'ana@vet.com', password: 'OtraClave123'),
        throwsA(isA<CredencialesInvalidasException>()),
      );
    });

    test('no compara la contraseña en texto plano', () async {
      final usuario = buildUsuario(email: 'ana@vet.com');
      repository = FakeUsuariosRepository(usuarios: [usuario]);
      useCase = IniciarSesionUseCase(repository, testHasher);

      final resultado = await useCase(
        email: 'ana@vet.com',
        password: testPassword,
      );

      expect(resultado.passwordHash, isNot(equals(testPassword)));
      expect(
        testHasher.verificar(testPassword, resultado.salt, resultado.passwordHash),
        isTrue,
      );
    });
  });
}
