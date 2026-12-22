import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/router/app_router.dart';
import 'package:veteproyecto/core/router/route_permissions.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/mascotas_query.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/reportes/presentation/pages/reportes_page.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/login_page.dart';
import 'package:veteproyecto/features/usuarios/presentation/pages/sin_permisos_page.dart';

import '../../../helpers/sesion_test_helpers.dart';
import '../../../helpers/usuarios_test_helpers.dart';

class _FakeTurnosRepository implements ITurnosRepository {
  @override
  Future<void> create(Turno turno) async {}
  @override
  Future<Turno?> getById(String id) async => null;
  @override
  Future<List<Turno>> getTurnosByRangoFecha(DateTime i, DateTime f) async =>
      const [];
  @override
  Future<List<Turno>> getTurnosByVeterinario(String id) async => const [];
  @override
  Future<List<Turno>> getTurnosByMascotaId(String id) async => const [];
  @override
  Future<void> update(Turno turno) async {}
}

class _FakeVeterinariosRepository implements IVeterinariosRepository {
  @override
  Future<List<Veterinario>> getAll({bool soloActivos = true}) async => const [];
  @override
  Future<Veterinario?> getById(String id) async => null;
  @override
  Future<void> create(Veterinario v) async {}
  @override
  Future<void> deactivate(String id) async {}
  @override
  Future<void> update(Veterinario v) async {}
}

class _FakeListaEsperaRepository implements IListaEsperaRepository {
  @override
  Future<List<ListaEsperaEntry>> getCandidatos({String? veterinarioId}) async =>
      const [];
  @override
  Future<ListaEsperaEntry?> getById(String id) async => null;
  @override
  Future<void> create(ListaEsperaEntry e) async {}
  @override
  Future<void> update(ListaEsperaEntry e) async {}
  @override
  Future<void> marcarPromovida(String id) async {}
  @override
  Future<void> cancelar(String id) async {}
}

List<Override> _shellOverrides(List<Override> sesion) => <Override>[
      ...sesion,
      mascotasPagedProvider.overrideWith(
        (ref, query) async => queryMascotas(mascotas: const [], query: query),
      ),
      propietariosListProvider
          .overrideWith((ref) async => const <Propietario>[]),
      alertasProvider.overrideWith((ref) async => const <Alerta>[]),
      turnosRepositoryProvider.overrideWithValue(_FakeTurnosRepository()),
      veterinariosRepositoryProvider
          .overrideWithValue(_FakeVeterinariosRepository()),
      listaEsperaRepositoryProvider
          .overrideWithValue(_FakeListaEsperaRepository()),
    ];

Widget _app(ProviderContainer container) => UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: AppTheme.darkTheme,
        routerConfig: container.read(appRouterProvider),
      ),
    );

void main() {
  group('route_permissions (REQ-093)', () {
    test('mapea rutas a permisos', () {
      expect(permisoDeRuta('/mascotas'), Permiso.mascotasVer);
      expect(permisoDeRuta('/mascotas/nueva'), Permiso.mascotasCrear);
      expect(permisoDeRuta('/mascotas/1/editar'), Permiso.mascotasEditar);
      expect(permisoDeRuta('/propietarios'), Permiso.clientesVer);
      expect(permisoDeRuta('/propietarios/nuevo'), Permiso.clientesCrear);
      expect(permisoDeRuta('/propietarios/1/editar'), Permiso.clientesEditar);
      expect(permisoDeRuta('/agenda'), Permiso.turnosVer);
      expect(permisoDeRuta('/agenda/veterinarios'), Permiso.veterinariosVer);
      expect(permisoDeRuta('/agenda/veterinarios/1/editar'),
          Permiso.veterinariosEditar);
      expect(permisoDeRuta('/recordatorios'), Permiso.recordatoriosVer);
      expect(permisoDeRuta('/recordatorios/configuracion'),
          Permiso.recordatoriosConfigurar);
      expect(permisoDeRuta('/reportes'), Permiso.reportesVer);
      expect(permisoDeRuta('/consultas/nueva'), Permiso.historiaClinicaCrear);
      expect(permisoDeRuta('/inventario'), Permiso.inventarioVer);
      expect(permisoDeRuta('/inventario/nuevo'), Permiso.inventarioCrear);
      expect(
        permisoDeRuta('/inventario/1/editar'),
        Permiso.inventarioEditar,
      );
      expect(
        permisoDeRuta('/inventario/1/baja'),
        Permiso.inventarioDarDeBaja,
      );
      expect(permisoDeRuta('/ventas/nueva'), Permiso.ventasCrear);
      expect(permisoDeRuta('/cobros'), Permiso.cobrosVer);
      expect(permisoDeRuta('/caja'), Permiso.cajaVer);
      expect(
        permisoDeRuta('/pedidos-proveedores'),
        Permiso.pedidosProveedorVer,
      );
      expect(
        permisoDeRuta('/pedidos-proveedores/nuevo'),
        Permiso.pedidosProveedorCrear,
      );
      expect(
        permisoDeRuta('/pedidos-proveedores/1/editar'),
        Permiso.pedidosProveedorEditar,
      );
      expect(permisoDeRuta('/usuarios'), Permiso.usuariosVer);
      expect(permisoDeRuta('/login'), isNull);
      expect(permisoDeRuta('/bootstrap'), isNull);
    });
  });

  group('resolverRedireccion (REQ-063/064/093)', () {
    test('sin usuarios → bootstrap', () {
      expect(
        resolverRedireccion(
            location: '/mascotas', hayUsuarios: false, usuario: null),
        '/bootstrap',
      );
      expect(
        resolverRedireccion(
            location: '/bootstrap', hayUsuarios: false, usuario: null),
        isNull,
      );
    });

    test('sin sesión → login', () {
      expect(
        resolverRedireccion(
            location: '/usuarios', hayUsuarios: true, usuario: null),
        '/login',
      );
      expect(
        resolverRedireccion(
            location: '/bootstrap', hayUsuarios: true, usuario: null),
        '/login',
      );
      expect(
        resolverRedireccion(
            location: '/login', hayUsuarios: true, usuario: null),
        isNull,
      );
    });

    test('con sesión en login/bootstrap → /mascotas', () {
      final admin = buildUsuario();
      expect(
        resolverRedireccion(
            location: '/login', hayUsuarios: true, usuario: admin),
        '/mascotas',
      );
      expect(
        resolverRedireccion(
            location: '/bootstrap', hayUsuarios: true, usuario: admin),
        '/mascotas',
      );
    });

    test('rol sin permiso → /sin-permisos', () {
      final recep = buildUsuario(
        id: 'r',
        email: 'r@v.com',
        rol: RolUsuario.recepcionista,
      );
      expect(
        resolverRedireccion(
          location: '/recordatorios/configuracion',
          hayUsuarios: true,
          usuario: recep,
        ),
        '/sin-permisos',
      );
      expect(
        resolverRedireccion(
            location: '/reportes', hayUsuarios: true, usuario: recep),
        '/sin-permisos',
      );
      expect(
        resolverRedireccion(
          location: '/configuracion',
          hayUsuarios: true,
          usuario: recep,
        ),
        '/sin-permisos',
      );

      final vet = buildUsuario(
        id: 'v-sin-permiso',
        email: 'vsp@v.com',
        rol: RolUsuario.veterinario,
      );
      expect(
        resolverRedireccion(
          location: '/ventas/nueva',
          hayUsuarios: true,
          usuario: vet,
        ),
        '/sin-permisos',
      );
    });

    test('rol con permiso  null', () {
      final vet = buildUsuario(
        id: 'v',
        email: 'v@v.com',
        rol: RolUsuario.veterinario,
      );
      final recep = buildUsuario(
        id: 'r2',
        email: 'r2@v.com',
        rol: RolUsuario.recepcionista,
      );
      expect(
        resolverRedireccion(
            location: '/mascotas/1/editar', hayUsuarios: true, usuario: vet),
        isNull,
      );
      expect(
        resolverRedireccion(
            location: '/mascotas/1/editar', hayUsuarios: true, usuario: recep),
        isNull,
      );
      expect(
        resolverRedireccion(
            location: '/propietarios/abc/editar',
            hayUsuarios: true,
            usuario: vet),
        isNull,
      );
      expect(
        resolverRedireccion(
            location: '/reportes', hayUsuarios: true, usuario: vet),
        isNull,
      );
      expect(
        resolverRedireccion(
          location: '/inventario',
          hayUsuarios: true,
          usuario: vet,
        ),
        isNull,
      );
      expect(
        resolverRedireccion(
          location: '/ventas/nueva',
          hayUsuarios: true,
          usuario: vet,
        ),
        '/sin-permisos',
      );
      for (final location in [
        '/cobros',
        '/caja',
        '/pedidos-proveedores',
        '/ventas/nueva',
        '/inventario/nuevo',
      ]) {
        expect(
          resolverRedireccion(
            location: location,
            hayUsuarios: true,
            usuario: recep,
          ),
          isNull,
          reason: location,
        );
      }
    });
  });

  group('Guardas con router (REQ-064/092)', () {
    testWidgets('sin usuarios redirige a bootstrap', (tester) async {
      final container = ProviderContainer(
        overrides: sesionOverrides(usuario: null, hayUsuarios: false),
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();
      expect(find.text('Configuración inicial'), findsWidgets);
    });

    testWidgets('sin sesión redirige a login', (tester) async {
      final container = ProviderContainer(
        overrides: sesionOverrides(usuario: null, hayUsuarios: true),
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('recepcionista sin acceso a usuarios ve sin-permisos',
        (tester) async {
      final container = ProviderContainer(
        overrides: _shellOverrides(sesionOverridesRecepcionista()),
      );
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);
      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();
      router.go('/usuarios');
      await tester.pumpAndSettle();
      expect(find.byType(SinPermisosPage), findsOneWidget);
    });

    testWidgets('recepcionista no ve destino Usuarios en nav', (tester) async {
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: _shellOverrides(sesionOverridesRecepcionista()),
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
            of: find.byType(NavigationBar), matching: find.text('Usuarios')),
        findsNothing,
      );
    });

    testWidgets('admin ve destino Reportes en nav', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: _shellOverrides(sesionOverridesAdmin()),
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
            of: find.byType(NavigationBar), matching: find.text('Reportes')),
        findsOneWidget,
      );
    });

    testWidgets('veterinario ve destino Reportes en nav', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: _shellOverrides(sesionOverridesVeterinario()),
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
            of: find.byType(NavigationBar), matching: find.text('Reportes')),
        findsOneWidget,
      );
    });

    testWidgets('recepcionista no ve destino Reportes en nav', (tester) async {
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: _shellOverrides(sesionOverridesRecepcionista()),
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
            of: find.byType(NavigationBar), matching: find.text('Reportes')),
        findsNothing,
      );
    });

    testWidgets('recepcionista ve Pedidos, Cobros y Caja en nav',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: _shellOverrides(sesionOverridesRecepcionista()),
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();

      for (final label in ['Pedidos', 'Cobros', 'Caja']) {
        expect(
          find.descendant(
              of: find.byType(NavigationBar), matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
      }
    });

    testWidgets('veterinario no ve Pedidos, Cobros ni Caja en nav',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: _shellOverrides(sesionOverridesVeterinario()),
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();

      for (final label in ['Pedidos', 'Cobros', 'Caja']) {
        expect(
          find.descendant(
              of: find.byType(NavigationBar), matching: find.text(label)),
          findsNothing,
          reason: label,
        );
      }
    });

    testWidgets('admin navega a Reportes desde bottom nav', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: _shellOverrides(sesionOverridesAdmin()),
      );
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);
      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byIcon(Icons.insights_outlined)));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/reportes');
      expect(find.byType(ReportesPage), findsOneWidget);
    });

    testWidgets('recepcionista recibe sin-permisos en /reportes',
        (tester) async {
      final container = ProviderContainer(
        overrides: _shellOverrides(sesionOverridesRecepcionista()),
      );
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);
      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();
      router.go('/reportes');
      await tester.pumpAndSettle();
      expect(find.byType(SinPermisosPage), findsOneWidget);
    });

    testWidgets('admin ve destino Usuarios en nav', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: _shellOverrides(sesionOverridesAdmin()),
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
            of: find.byType(NavigationBar), matching: find.text('Usuarios')),
        findsOneWidget,
      );
    });

    testWidgets(
        'cambio de rol del usuario logueado re-evalúa la navegación '
        '(REQ-095)', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final admin = buildUsuario(rol: RolUsuario.administrador);
      final repository = FakeUsuariosRepository(usuarios: [admin]);
      final authRepository = FakeAuthRepository(usuario: admin);
      final notifier = buildSesionNotifier(
        iniciarSesion: FakeIniciarSesionUseCase(usuario: admin),
        authRepository: authRepository,
        repository: repository,
        hayUsuarios: true,
      );
      await notifier.login(email: admin.email, password: testPassword);

      final container = ProviderContainer(
        overrides: _shellOverrides([
          sesionProvider.overrideWith((ref) => notifier),
        ]),
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
            of: find.byType(NavigationBar), matching: find.text('Usuarios')),
        findsOneWidget,
      );

      final veterinario = await repository.actualizar(
        id: admin.id,
        nombre: admin.nombre,
        email: admin.email,
        rol: RolUsuario.veterinario,
        activo: admin.activo,
      );
      authRepository.actual = veterinario;
      await notifier.revalidarSesion();
      await tester.pumpAndSettle();

      expect(
        find.descendant(
            of: find.byType(NavigationBar), matching: find.text('Usuarios')),
        findsNothing,
      );
    });

    testWidgets('baja del usuario logueado redirige a /login (REQ-095)',
        (tester) async {
      final admin = buildUsuario();
      final repository = FakeUsuariosRepository(usuarios: [admin]);
      final notifier = buildSesionNotifier(
        iniciarSesion: FakeIniciarSesionUseCase(usuario: admin),
        repository: repository,
        hayUsuarios: true,
      );
      await notifier.login(email: admin.email, password: testPassword);

      final container = ProviderContainer(
        overrides: _shellOverrides([
          sesionProvider.overrideWith((ref) => notifier),
        ]),
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsNothing);

      await repository.darDeBaja(admin.id);
      await notifier.revalidarSesion();
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets(
        'Cerrar sesión desde HomeShell vuelve a /login y bloquea '
        'rutas privadas (REQ-062)', (tester) async {
      final admin = buildUsuario();
      final repository = FakeUsuariosRepository(usuarios: [admin]);
      final notifier = buildSesionNotifier(
        iniciarSesion: FakeIniciarSesionUseCase(usuario: admin),
        repository: repository,
        hayUsuarios: true,
      );
      await notifier.login(email: admin.email, password: testPassword);

      final container = ProviderContainer(
        overrides: _shellOverrides([
          sesionProvider.overrideWith((ref) => notifier),
        ]),
      );
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);

      await tester.pumpWidget(_app(container));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsNothing);

      await tester.tap(find.byTooltip('Cerrar sesión'));
      await tester.pumpAndSettle();

      expect(notifier.state.usuario, isNull);
      expect(find.byType(LoginPage), findsOneWidget);

      router.go('/usuarios');
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/login');
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });
}
