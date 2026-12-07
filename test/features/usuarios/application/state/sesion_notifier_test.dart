import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';

import '../../../../helpers/usuarios_test_helpers.dart';

void main() {
  ProviderContainer buildContainer({
    FakeIniciarSesionUseCase? iniciarSesion,
    FakeBootstrapAdminUseCase? bootstrapAdmin,
    FakeAuthRepository? authRepository,
    FakeUsuariosRepository? repository,
    bool hayUsuarios = false,
  }) {
    return ProviderContainer(
      overrides: [
        sesionProvider.overrideWith(
          (ref) => buildSesionNotifier(
            iniciarSesion: iniciarSesion,
            bootstrapAdmin: bootstrapAdmin,
            authRepository: authRepository,
            repository: repository,
            hayUsuarios: hayUsuarios,
          ),
        ),
      ],
    );
  }

  group('SesionNotifier - REQ-060/REQ-062/REQ-063', () {
    test('estado inicial sin usuario y con hayUsuarios del repositorio', () {
      final container = buildContainer(hayUsuarios: true);
      addTearDown(container.dispose);

      final state = container.read(sesionProvider);

      expect(state.usuario, isNull);
      expect(state.autenticado, isFalse);
      expect(state.hayUsuarios, isTrue);
    });

    test('login abre la sesión y marca hayUsuarios', () async {
      final usuario = buildUsuario();
      final fake = FakeIniciarSesionUseCase(usuario: usuario);
      final container = buildContainer(iniciarSesion: fake);
      addTearDown(container.dispose);

      final resultado = await container
          .read(sesionProvider.notifier)
          .login(email: '  ANA@VET.COM ', password: testPassword);

      expect(resultado, usuario);
      expect(fake.lastEmail, '  ANA@VET.COM ');
      expect(fake.lastPassword, testPassword);

      final state = container.read(sesionProvider);
      expect(state.usuario, usuario);
      expect(state.autenticado, isTrue);
      expect(state.hayUsuarios, isTrue);
    });

    test('login con error no abre sesión y propaga la excepción', () async {
      final fake = FakeIniciarSesionUseCase(
        error: const CredencialesInvalidasException(),
      );
      final container = buildContainer(iniciarSesion: fake);
      addTearDown(container.dispose);

      await expectLater(
        container
            .read(sesionProvider.notifier)
            .login(email: 'ana@vet.com', password: 'mal'),
        throwsA(isA<CredencialesInvalidasException>()),
      );

      final state = container.read(sesionProvider);
      expect(state.usuario, isNull);
      expect(state.hayUsuarios, isFalse);
    });

    test('logout limpia el usuario y conserva hayUsuarios', () async {
      final fake = FakeIniciarSesionUseCase(usuario: buildUsuario());
      final container = buildContainer(iniciarSesion: fake);
      addTearDown(container.dispose);

      final notifier = container.read(sesionProvider.notifier);
      await notifier.login(email: 'ana@vet.com', password: testPassword);
      notifier.logout();

      final state = container.read(sesionProvider);
      expect(state.usuario, isNull);
      expect(state.autenticado, isFalse);
      expect(state.hayUsuarios, isTrue);
    });

    test('bootstrap crea el administrador y abre sesión', () async {
      final admin = buildUsuario(rol: RolUsuario.administrador);
      final fake = FakeBootstrapAdminUseCase(usuario: admin);
      final container = buildContainer(bootstrapAdmin: fake);
      addTearDown(container.dispose);

      final resultado = await container.read(sesionProvider.notifier).bootstrap(
            nombre: 'Ana',
            email: 'ana@vet.com',
            password: testPassword,
          );

      expect(resultado, admin);
      expect(fake.lastNombre, 'Ana');
      expect(fake.lastEmail, 'ana@vet.com');

      final state = container.read(sesionProvider);
      expect(state.usuario, admin);
      expect(state.hayUsuarios, isTrue);
    });

    test('bootstrap con error no abre sesión', () async {
      final fake = FakeBootstrapAdminUseCase(
        error: const UsuarioValidationException('sin permiso'),
      );
      final container = buildContainer(bootstrapAdmin: fake);
      addTearDown(container.dispose);

      await expectLater(
        container.read(sesionProvider.notifier).bootstrap(
              nombre: 'Ana',
              email: 'ana@vet.com',
              password: testPassword,
            ),
        throwsA(isA<UsuarioValidationException>()),
      );

      expect(container.read(sesionProvider).usuario, isNull);
    });

    test('reiniciar la app pierde la sesión en memoria (REQ-062)', () async {
      final usuario = buildUsuario();
      final fake = FakeIniciarSesionUseCase(usuario: usuario);
      final primera = buildContainer(iniciarSesion: fake, hayUsuarios: true);
      await primera.read(sesionProvider.notifier).login(
            email: usuario.email,
            password: testPassword,
          );
      expect(primera.read(sesionProvider).autenticado, isTrue);
      primera.dispose();

      final reiniciada = buildContainer(hayUsuarios: true);
      addTearDown(reiniciada.dispose);

      final estado = reiniciada.read(sesionProvider);
      expect(estado.usuario, isNull);
      expect(estado.autenticado, isFalse);
      expect(estado.hayUsuarios, isTrue);
    });

    test('revalidarSesion refleja el cambio de rol (REQ-095)', () async {
      final admin = buildUsuario(rol: RolUsuario.administrador);
      final authRepository = FakeAuthRepository(usuario: admin);
      final fake = FakeIniciarSesionUseCase(usuario: admin);
      final container = buildContainer(
        iniciarSesion: fake,
        authRepository: authRepository,
        repository: FakeUsuariosRepository(usuarios: [admin]),
        hayUsuarios: true,
      );
      addTearDown(container.dispose);

      final notifier = container.read(sesionProvider.notifier);
      await notifier.login(email: admin.email, password: testPassword);
      authRepository.actual = admin.copyWith(rol: RolUsuario.veterinario);

      await notifier.revalidarSesion();

      final state = container.read(sesionProvider);
      expect(state.usuario?.rol, RolUsuario.veterinario);
      expect(state.autenticado, isTrue);
    });

    test('revalidarSesion cierra la sesión si el usuario fue dado de baja '
        '(REQ-095)', () async {
      final usuario = buildUsuario();
      final authRepository = FakeAuthRepository(usuario: usuario);
      final fake = FakeIniciarSesionUseCase(usuario: usuario);
      final container = buildContainer(
        iniciarSesion: fake,
        authRepository: authRepository,
        repository: FakeUsuariosRepository(usuarios: [usuario]),
        hayUsuarios: true,
      );
      addTearDown(container.dispose);

      final notifier = container.read(sesionProvider.notifier);
      await notifier.login(email: usuario.email, password: testPassword);
      authRepository.actual = usuario.copyWith(activo: false);

      await notifier.revalidarSesion();

      final state = container.read(sesionProvider);
      expect(state.usuario, isNull);
      expect(state.autenticado, isFalse);
      expect(state.hayUsuarios, isTrue);
    });

    test('revalidarSesion sin sesión no hace nada (REQ-095)', () async {
      final container = buildContainer(hayUsuarios: true);
      addTearDown(container.dispose);

      await container.read(sesionProvider.notifier).revalidarSesion();

      expect(container.read(sesionProvider).usuario, isNull);
    });
  });
}
