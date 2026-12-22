import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/router/app_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/mascotas_query.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/mascotas_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/reportes/presentation/pages/reportes_page.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/agenda_page.dart';

import '../../helpers/sesion_test_helpers.dart';

class _FakeTurnosRepository implements ITurnosRepository {
  @override
  Future<void> create(Turno turno) async {}
  @override
  Future<Turno?> getById(String id) async => null;
  @override
  Future<List<Turno>> getTurnosByRangoFecha(
          DateTime inicio, DateTime fin) async =>
      const [];
  @override
  Future<List<Turno>> getTurnosByVeterinario(String veterinarioId) async =>
      const [];
  @override
  Future<List<Turno>> getTurnosByMascotaId(String mascotaId) async => const [];
  @override
  Future<void> update(Turno turno) async {}
}

class _FakeVeterinariosRepository implements IVeterinariosRepository {
  @override
  Future<List<Veterinario>> getAll({bool soloActivos = true}) async => const [];
  @override
  Future<Veterinario?> getById(String id) async => null;
  @override
  Future<void> create(Veterinario veterinario) async {}
  @override
  Future<void> deactivate(String id) async {}
  @override
  Future<void> update(Veterinario veterinario) async {}
}

class _FakeListaEsperaRepository implements IListaEsperaRepository {
  @override
  Future<List<ListaEsperaEntry>> getCandidatos({String? veterinarioId}) async =>
      const [];
  @override
  Future<ListaEsperaEntry?> getById(String id) async => null;
  @override
  Future<void> create(ListaEsperaEntry entry) async {}
  @override
  Future<void> update(ListaEsperaEntry entry) async {}
  @override
  Future<void> marcarPromovida(String id) async {}
  @override
  Future<void> cancelar(String id) async {}
}

Alerta _alerta(String clave) => Alerta(
      clave: clave,
      tipo: TipoAlerta.turno,
      mascotaId: 'm1',
      mascotaNombre: 'Luna',
      propietarioId: 'p1',
      propietarioNombre: 'Ana Pérez',
      fechaEvento: DateTime(2026, 11, 12, 10, 30),
      motivo: 'Control anual',
      telefonoRaw: '+54 9 11 1234-5678',
    );

List<Override> _baseOverrides() => <Override>[
      ...sesionOverridesAdmin(),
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

GoRouter _plainRouter() => GoRouter(
      initialLocation: '/mascotas',
      routes: construirRutas(),
    );

void main() {
  group('appRouter — rutas existentes', () {
    test('resuelve /propietarios/:id/editar', () {
      final match = _plainRouter()
          .configuration
          .findMatch(Uri.parse('/propietarios/abc-123/editar'));
      expect(match.error, isNull);
      expect(match.fullPath, '/propietarios/:id/editar');
      expect(match.pathParameters['id'], 'abc-123');
    });

    test('resuelve /propietarios/:id', () {
      final match = _plainRouter()
          .configuration
          .findMatch(Uri.parse('/propietarios/abc-123'));
      expect(match.error, isNull);
      expect(match.fullPath, '/propietarios/:id');
    });

    test('resuelve /agenda', () {
      final match =
          _plainRouter().configuration.findMatch(Uri.parse('/agenda'));
      expect(match.error, isNull);
      expect(match.fullPath, '/agenda');
    });

    test('resuelve /agenda/veterinarios y su formulario de edición', () {
      final router = _plainRouter();
      final listado =
          router.configuration.findMatch(Uri.parse('/agenda/veterinarios'));
      final editar = router.configuration
          .findMatch(Uri.parse('/agenda/veterinarios/abc-123/editar'));

      expect(listado.error, isNull);
      expect(listado.fullPath, '/agenda/veterinarios');
      expect(editar.error, isNull);
      expect(editar.fullPath, '/agenda/veterinarios/:id/editar');
      expect(editar.pathParameters['id'], 'abc-123');
    });

    test('resuelve /inventario y /ventas/nueva', () {
      final router = _plainRouter();
      final inventario =
          router.configuration.findMatch(Uri.parse('/inventario'));
      final venta = router.configuration.findMatch(Uri.parse('/ventas/nueva'));

      expect(inventario.error, isNull);
      expect(inventario.fullPath, '/inventario');
      expect(venta.error, isNull);
      expect(venta.fullPath, '/ventas/nueva');
    });

    test('resuelve /caja, /cobros y /pedidos-proveedores', () {
      final router = _plainRouter();
      final caja = router.configuration.findMatch(Uri.parse('/caja'));
      final cobros = router.configuration.findMatch(Uri.parse('/cobros'));
      final pedidos =
          router.configuration.findMatch(Uri.parse('/pedidos-proveedores'));
      final nuevo = router.configuration
          .findMatch(Uri.parse('/pedidos-proveedores/nuevo'));
      final editar = router.configuration
          .findMatch(Uri.parse('/pedidos-proveedores/abc-123/editar'));

      expect(caja.error, isNull);
      expect(caja.fullPath, '/caja');
      expect(cobros.error, isNull);
      expect(cobros.fullPath, '/cobros');
      expect(pedidos.error, isNull);
      expect(pedidos.fullPath, '/pedidos-proveedores');
      expect(nuevo.error, isNull);
      expect(nuevo.fullPath, '/pedidos-proveedores/nuevo');
      expect(editar.error, isNull);
      expect(editar.fullPath, '/pedidos-proveedores/:id/editar');
      expect(editar.pathParameters['id'], 'abc-123');
    });

    test('resuelve /reportes', () {
      final match =
          _plainRouter().configuration.findMatch(Uri.parse('/reportes'));
      expect(match.error, isNull);
      expect(match.fullPath, '/reportes');
    });

    test('resuelve /agenda/:id', () {
      final match =
          _plainRouter().configuration.findMatch(Uri.parse('/agenda/abc-123'));
      expect(match.error, isNull);
      expect(match.fullPath, '/agenda/:id');
      expect(match.pathParameters['id'], 'abc-123');
    });

    test('resuelve /recordatorios y configuracion', () {
      final r = _plainRouter();
      expect(
          r.configuration.findMatch(Uri.parse('/recordatorios')).error, isNull);
      expect(
        r.configuration
            .findMatch(Uri.parse('/recordatorios/configuracion'))
            .error,
        isNull,
      );
    });
  });

  group('appRouter — navegación shell (admin)', () {
    testWidgets('navega a Agenda desde bottom nav', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(overrides: _baseOverrides());
      final router = container.read(appRouterProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MascotasPage), findsOneWidget);
      await tester.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.calendar_today),
      ));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/agenda');
      expect(find.byType(AgendaPage), findsOneWidget);

      // Dispose explícito y síncrono (no `addTearDown`): AgendaPage contiene
      // `ListaEsperaPanel`, que mantiene un sondeo periódico
      // (`promocionesDisponiblesProvider`) mientras algo lo observe. Con
      // `UncontrolledProviderScope` el container no se dispone solo al
      // desmontar el widget, y el chequeo de "sin timers pendientes" de
      // Flutter corre antes de que `addTearDown` llegue a ejecutarse.
      container.dispose();
    });

    testWidgets('navega a Reportes desde bottom nav', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(overrides: _baseOverrides());
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.insights_outlined),
      ));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/reportes');
      expect(find.byType(ReportesPage), findsOneWidget);
    });

    testWidgets('badge de recordatorios y navegación', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final overrides = <Override>[
        ...sesionOverridesAdmin(),
        mascotasPagedProvider.overrideWith(
          (ref, query) async => queryMascotas(mascotas: const [], query: query),
        ),
        propietariosListProvider.overrideWith(
          (ref) async => const <Propietario>[],
        ),
        alertasProvider.overrideWith(
          (ref) async => [_alerta('turno:1'), _alerta('turno:2')],
        ),
        turnosRepositoryProvider.overrideWithValue(_FakeTurnosRepository()),
        veterinariosRepositoryProvider
            .overrideWithValue(_FakeVeterinariosRepository()),
        listaEsperaRepositoryProvider
            .overrideWithValue(_FakeListaEsperaRepository()),
      ];
      final container = ProviderContainer(overrides: overrides);
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
            of: find.byType(NavigationBar), matching: find.text('2')),
        findsOneWidget,
      );
      await tester.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.notifications_outlined),
      ));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/recordatorios');
    });
  });
}
