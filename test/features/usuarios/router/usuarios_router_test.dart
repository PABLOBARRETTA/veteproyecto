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
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';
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
  Future<void> marcarPromovida(String id) async {}
  @override
  Future<void> cancelar(String id) async {}
}

List<Override> _shellOverrides(List<Override> sesion) => <Override>[
      ...sesion,
      mascotasPagedProvider.overrideWith(
        (ref, query) async => queryMascotas(mascotas: const [], query: query),
      ),
      propietariosListProvider.overrideWith((ref) async => const <Propietario>[]),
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
      expect(permisoDeRuta('/recordatorios'), Permiso.recordatoriosVer);
      expect(permisoDeRuta('/recordatorios/configuracion'),
          Permiso.recordatoriosConfigurar);
      expect(
          permisoDeRuta('/consultas/nueva'), Permiso.historiaClinicaCrear);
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
            location: '/mascotas/1/editar', hayUsuarios: true, usuario: recep),
        '/sin-permisos',
      );
      expect(
        resolverRedireccion(
          location: '/recordatorios/configuracion',
          hayUsuarios: true,
          usuario: recep,
        ),
        '/sin-permisos',
      );
    });

    test('rol con permiso → null', () {
      final vet = buildUsuario(
        id: 'v',
        email: 'v@v.com',
        rol: RolUsuario.veterinario,
      );
      expect(
        resolverRedireccion(
            location: '/mascotas/1/editar', hayUsuarios: true, usuario: vet),
        isNull,
      );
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

    testWidgets('admin ve destino Usuarios en nav', (tester) async {
      tester.view.physicalSize = const Size(1100, 2400);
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
  });
}
