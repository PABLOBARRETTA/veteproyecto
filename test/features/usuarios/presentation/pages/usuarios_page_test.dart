import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/router/app_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/sin_permisos_page.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/usuarios_page.dart';

import '../../../../helpers/sesion_test_helpers.dart';
import '../../../../helpers/usuarios_test_helpers.dart';

void _setTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Usuario _u({
  required String id,
  required String nombre,
  required String email,
  RolUsuario rol = RolUsuario.veterinario,
  bool activo = true,
}) {
  return buildUsuario(
    id: id,
    nombre: nombre,
    email: email,
    rol: rol,
    activo: activo,
  );
}

Widget _appWithRouter(ProviderContainer container) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(
      theme: AppTheme.darkTheme,
      routerConfig: container.read(appRouterProvider),
    ),
  );
}

void main() {
  group('UsuariosPage - Slice 6 (REQ-080/082/084)', () {
    testWidgets('Admin lista usuarios, busca y ve estados vacíos', (tester) async {
      _setTallSurface(tester);
      final repo = FakeUsuariosRepository(usuarios: [
        _u(id: 'u1', nombre: 'Ana Admin', email: 'ana@vet.com', rol: RolUsuario.administrador),
        _u(id: 'u2', nombre: 'Bruno Vet', email: 'bruno@vet.com'),
        _u(id: 'u3', nombre: 'Carla Baja', email: 'carla@vet.com', activo: false),
      ]);
      final container = ProviderContainer(overrides: [
        ...sesionOverridesAdmin(),
        usuariosRepositoryProvider.overrideWithValue(repo),
      ]);
      addTearDown(container.dispose);

      await tester.pumpWidget(_appWithRouter(container));
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/usuarios');
      await tester.pumpAndSettle();

      expect(find.byType(UsuariosPage), findsOneWidget);
      expect(find.text('Ana Admin'), findsOneWidget);
      expect(find.textContaining('ana@vet.com'), findsOneWidget);
      expect(find.textContaining('Administrador'), findsOneWidget);
      expect(find.text('Activo'), findsWidgets);
      expect(find.text('Inactivo'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('usuarios-search-field')), 'bruno');
      await tester.pumpAndSettle();
      expect(find.text('Bruno Vet'), findsOneWidget);
      expect(find.text('Ana Admin'), findsNothing);

      await tester.tap(find.byTooltip('Limpiar búsqueda'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('usuarios-search-field')), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No hay resultados para la búsqueda'), findsOneWidget);
    });

    testWidgets('Admin crea usuario nuevo', (tester) async {
      _setTallSurface(tester);
      final repo = FakeUsuariosRepository(usuarios: [
        _u(id: 'admin', nombre: 'Admin', email: 'admin@vet.com', rol: RolUsuario.administrador),
      ]);
      final container = ProviderContainer(overrides: [
        ...sesionOverridesAdmin(),
        usuariosRepositoryProvider.overrideWithValue(repo),
        passwordHasherProvider.overrideWithValue(testHasher),
      ]);
      addTearDown(container.dispose);

      await tester.pumpWidget(_appWithRouter(container));
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/usuarios');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('nuevo-usuario-fab')));
      await tester.pumpAndSettle();
      expect(find.text('Nuevo usuario'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('usuario-nombre')), 'Nuevo Vet');
      await tester.enterText(find.byKey(const Key('usuario-email')), 'nuevo@vet.com');
      await tester.tap(find.byKey(const Key('usuario-rol')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Veterinario').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('usuario-password')), 'Secreta123');
      await tester.ensureVisible(find.byKey(const Key('usuario-guardar')));
      await tester.tap(find.byKey(const Key('usuario-guardar')));
      await tester.pumpAndSettle();

      expect(find.text('Usuario creado'), findsOneWidget);
      expect(find.byType(UsuariosPage), findsOneWidget);
      final all = await repo.getAll();
      expect(all.any((u) => u.email == 'nuevo@vet.com' && u.rol == RolUsuario.veterinario), isTrue);
    });

    testWidgets('Admin edita usuario y resetea contraseña', (tester) async {
      _setTallSurface(tester);
      final repo = FakeUsuariosRepository(usuarios: [
        _u(id: 'admin', nombre: 'Admin', email: 'admin@vet.com', rol: RolUsuario.administrador),
        _u(id: 'vet-1', nombre: 'Bruno', email: 'bruno@vet.com', rol: RolUsuario.veterinario),
      ]);
      final container = ProviderContainer(overrides: [
        ...sesionOverridesAdmin(),
        usuariosRepositoryProvider.overrideWithValue(repo),
        passwordHasherProvider.overrideWithValue(testHasher),
      ]);
      addTearDown(container.dispose);

      await tester.pumpWidget(_appWithRouter(container));
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/usuarios');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('editar-vet-1')));
      await tester.pumpAndSettle();
      expect(find.text('Editar usuario'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Bruno'), findsWidgets);

      await tester.enterText(find.byKey(const Key('usuario-nombre')), 'Bruno Editado');
      await tester.enterText(find.byKey(const Key('usuario-email')), 'bruno2@vet.com');
      await tester.enterText(find.byKey(const Key('usuario-password')), 'NuevaClave123');
      await tester.ensureVisible(find.byKey(const Key('usuario-guardar')));
      await tester.tap(find.byKey(const Key('usuario-guardar')));
      await tester.pumpAndSettle();

      expect(find.text('Usuario actualizado'), findsOneWidget);
      final actualizado = await repo.getById('vet-1');
      expect(actualizado!.nombre, 'Bruno Editado');
      expect(actualizado.email, 'bruno2@vet.com');
      expect(
        testHasher.verificar('NuevaClave123', actualizado.salt, actualizado.passwordHash),
        isTrue,
      );
    });

    testWidgets('Admin da de baja usuario', (tester) async {
      _setTallSurface(tester);
      final repo = FakeUsuariosRepository(usuarios: [
        _u(id: 'admin', nombre: 'Admin', email: 'admin@vet.com', rol: RolUsuario.administrador),
        _u(id: 'vet-1', nombre: 'Bruno', email: 'bruno@vet.com', rol: RolUsuario.veterinario),
      ]);
      // sesión admin debe ser id 'admin' para que la baja desde otro id pase
      final adminSesion = buildUsuario(
        id: 'admin',
        nombre: 'Admin',
        email: 'admin@vet.com',
        rol: RolUsuario.administrador,
      );
      final container = ProviderContainer(overrides: [
        ...sesionOverrides(usuario: adminSesion),
        usuariosRepositoryProvider.overrideWithValue(repo),
      ]);
      addTearDown(container.dispose);

      await tester.pumpWidget(_appWithRouter(container));
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/usuarios');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('baja-vet-1')));
      await tester.pumpAndSettle();
      expect(find.text('Dar de baja'), findsOneWidget);
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(find.text('Usuario dado de baja'), findsOneWidget);
      final vet = await repo.getById('vet-1');
      expect(vet!.activo, isFalse);
    });

    testWidgets('no-Admin cae en /sin-permisos al abrir gestión de usuarios', (tester) async {
      _setTallSurface(tester);
      final repo = FakeUsuariosRepository(usuarios: [
        _u(id: 'u1', nombre: 'Ana', email: 'ana@vet.com'),
      ]);
      final container = ProviderContainer(overrides: [
        ...sesionOverridesVeterinario(),
        usuariosRepositoryProvider.overrideWithValue(repo),
      ]);
      addTearDown(container.dispose);

      await tester.pumpWidget(_appWithRouter(container));
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/usuarios');
      await tester.pumpAndSettle();
      expect(find.byType(SinPermisosPage), findsOneWidget);

      container.read(appRouterProvider).go('/usuarios/nuevo');
      await tester.pumpAndSettle();
      expect(find.byType(SinPermisosPage), findsOneWidget);

      container.read(appRouterProvider).go('/usuarios/u1/editar');
      await tester.pumpAndSettle();
      expect(find.byType(SinPermisosPage), findsOneWidget);
    });

    testWidgets('estado vacío sin usuarios', (tester) async {
      _setTallSurface(tester);
      final repo = FakeUsuariosRepository(usuarios: const []);
      final container = ProviderContainer(overrides: [
        ...sesionOverridesAdmin(),
        usuariosRepositoryProvider.overrideWithValue(repo),
      ]);
      addTearDown(container.dispose);

      await tester.pumpWidget(_appWithRouter(container));
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/usuarios');
      await tester.pumpAndSettle();
      expect(find.text('No hay usuarios registrados'), findsOneWidget);
    });
  });
}
