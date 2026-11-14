import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:veteproyecto/features/recordatorios/presentation/pages/recordatorios_page.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/agenda_page.dart';

/// Fakes mínimos para que el `appRouter` real pueda rendir `MascotasPage` y
/// `AgendaPage` sin tocar Hive (REQ-001 Esc. "Navegar a Agenda").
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
  Future<List<Turno>> getTurnosByMascotaId(String mascotaId) async =>
      const [];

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
  Future<void> marcarPromovida(String id) async {}

  @override
  Future<void> cancelar(String id) async {}
}

Alerta _alerta(String clave) {
  return Alerta(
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
}

void main() {
  group('appRouter — ruta de edición de propietario (REQ-002)', () {
    test('resuelve /propietarios/:id/editar con el id como path parameter', () {
      final match = appRouter.configuration.findMatch(
        Uri.parse('/propietarios/abc-123/editar'),
      );

      expect(match.error, isNull);
      expect(match.fullPath, '/propietarios/:id/editar');
      expect(match.pathParameters['id'], 'abc-123');
    });

    test('mantiene la ruta de detalle /propietarios/:id', () {
      final match = appRouter.configuration.findMatch(
        Uri.parse('/propietarios/abc-123'),
      );

      expect(match.error, isNull);
      expect(match.fullPath, '/propietarios/:id');
      expect(match.pathParameters['id'], 'abc-123');
    });
  });

  group('appRouter — agenda (REQ-001)', () {
    test('resuelve /agenda sin error', () {
      final match = appRouter.configuration.findMatch(Uri.parse('/agenda'));

      expect(match.error, isNull);
      expect(match.fullPath, '/agenda');
    });

    testWidgets(
        'tocar el destino Agenda en el bottom nav navega a /agenda y '
        'muestra la AgendaPage', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mascotasPagedProvider.overrideWith(
              (ref, query) async =>
                  queryMascotas(mascotas: const [], query: query),
            ),
            propietariosListProvider.overrideWith(
              (ref) async => const <Propietario>[],
            ),
            alertasProvider.overrideWith((ref) async => const <Alerta>[]),
            turnosRepositoryProvider.overrideWithValue(_FakeTurnosRepository()),
            veterinariosRepositoryProvider
                .overrideWithValue(_FakeVeterinariosRepository()),
            listaEsperaRepositoryProvider
                .overrideWithValue(_FakeListaEsperaRepository()),
          ],
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: appRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MascotasPage), findsOneWidget);

      final destinoAgenda = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Agenda'),
      );
      expect(destinoAgenda, findsOneWidget);

      await tester.tap(destinoAgenda);
      await tester.pumpAndSettle();

      expect(appRouter.routeInformationProvider.value.uri.path, '/agenda');
      expect(find.byType(AgendaPage), findsOneWidget);
    });
  });

  group('appRouter — detalle de turno (REQ-002)', () {
    test('resuelve /agenda/:id con el id como path parameter', () {
      final match = appRouter.configuration.findMatch(
        Uri.parse('/agenda/abc-123'),
      );

      expect(match.error, isNull);
      expect(match.fullPath, '/agenda/:id');
      expect(match.pathParameters['id'], 'abc-123');
    });
  });

  group('appRouter — recordatorios (REQ-003)', () {
    test('resuelve /recordatorios sin error', () {
      final match = appRouter.configuration.findMatch(
        Uri.parse('/recordatorios'),
      );

      expect(match.error, isNull);
      expect(match.fullPath, '/recordatorios');
    });

    test('resuelve /recordatorios/configuracion sin error', () {
      final match = appRouter.configuration.findMatch(
        Uri.parse('/recordatorios/configuracion'),
      );

      expect(match.error, isNull);
      expect(match.fullPath, '/recordatorios/configuracion');
    });

    testWidgets(
        'el badge muestra la cantidad de alertas y navega a /recordatorios',
        (tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mascotasPagedProvider.overrideWith(
              (ref, query) async =>
                  queryMascotas(mascotas: const [], query: query),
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
          ],
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: appRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final badge = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('2'),
      );
      expect(badge, findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Recordatorios'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        appRouter.routeInformationProvider.value.uri.path,
        '/recordatorios',
      );
      expect(find.byType(RecordatoriosPage), findsOneWidget);
    });
  });
}
