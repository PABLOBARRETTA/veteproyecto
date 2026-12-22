import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_estado.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/agenda_page.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/turno_detail_page.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

import '../../../../helpers/sesion_test_helpers.dart';
import '../../../../helpers/usuarios_test_helpers.dart';

/// Fake en memoria de [ITurnosRepository] (mismo patrón que
/// `test/features/turnos/presentation/pages/turno_form_page_test.dart`).
class _FakeTurnosRepository implements ITurnosRepository {
  final Map<String, Turno> store = {};

  @override
  Future<void> create(Turno turno) async => store[turno.id] = turno;

  @override
  Future<Turno?> getById(String id) async => store[id];

  @override
  Future<List<Turno>> getTurnosByRangoFecha(
      DateTime inicio, DateTime fin) async {
    return store.values
        .where((t) =>
            t.fechaHoraInicio.isBefore(fin) && inicio.isBefore(t.fechaHoraFin))
        .toList();
  }

  @override
  Future<List<Turno>> getTurnosByVeterinario(String veterinarioId) async {
    return store.values.where((t) => t.veterinarioId == veterinarioId).toList();
  }

  @override
  Future<List<Turno>> getTurnosByMascotaId(String mascotaId) async {
    return store.values.where((t) => t.mascotaId == mascotaId).toList();
  }

  @override
  Future<void> update(Turno turno) async => store[turno.id] = turno;
}

class _FakeVeterinariosRepository implements IVeterinariosRepository {
  final List<Veterinario> veterinarios;
  _FakeVeterinariosRepository(this.veterinarios);

  @override
  Future<List<Veterinario>> getAll({bool soloActivos = true}) async =>
      veterinarios;

  @override
  Future<Veterinario?> getById(String id) async =>
      veterinarios.where((v) => v.id == id).firstOrNull;

  @override
  Future<void> create(Veterinario veterinario) async {}
  @override
  Future<void> deactivate(String id) async {}
  @override
  Future<void> update(Veterinario veterinario) async {}
}

/// Fake en memoria de [IListaEsperaRepository] para el flujo Ausente→propuesta
/// (REQ-006 Esc.6.2): devuelve los candidatos sembrados y registra si alguna
/// entry fue promovida (no debe ocurrir al solo marcar Ausente).
class _FakeListaEsperaRepository implements IListaEsperaRepository {
  final List<ListaEsperaEntry> candidatos;
  final List<String> promovidas = [];

  _FakeListaEsperaRepository([this.candidatos = const []]);

  @override
  Future<List<ListaEsperaEntry>> getCandidatos({String? veterinarioId}) async {
    return candidatos.where((c) {
      if (veterinarioId == null) return true;
      return c.veterinarioId == veterinarioId || c.veterinarioId == null;
    }).toList();
  }

  @override
  Future<ListaEsperaEntry?> getById(String id) async =>
      candidatos.where((c) => c.id == id).firstOrNull;

  @override
  Future<void> create(ListaEsperaEntry entry) async {}

  @override
  Future<void> update(ListaEsperaEntry entry) async {}

  @override
  Future<void> marcarPromovida(String id) async => promovidas.add(id);

  @override
  Future<void> cancelar(String id) async {}
}

Veterinario _vet(String id, String nombre, {String? usuarioId}) => Veterinario(
      id: id,
      nombre: nombre,
      usuarioId: usuarioId,
      activo: true,
      fechaAlta: DateTime(2026, 1, 1),
    );

Turno _turno({
  required String id,
  required String veterinarioId,
  required DateTime inicio,
  String motivo = 'Control general',
  TurnoEstado estado = TurnoEstado.pendiente,
}) =>
    Turno(
      id: id,
      mascotaId: 'm-$id',
      veterinarioId: veterinarioId,
      fechaHoraInicio: inicio,
      fechaHoraFin: inicio.add(const Duration(hours: 1)),
      estado: estado,
      motivo: motivo,
      fechaAlta: DateTime(2026, 1, 1),
    );

/// Viewport ampliado (mismo patrón que `consulta_form_page_test.dart`): las
/// franjas horarias de la vista diaria no entran en el tamaño default de
/// test (800x600) — agrandar la ventana evita depender de scroll manual.
void _ampliarViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Mascota _mascota(String id, String nombre) => Mascota(
      id: id,
      nombre: nombre,
      especie: Especie.perro,
      sexo: Sexo.macho,
      propietarioId: 'p-1',
      fechaAlta: DateTime(2026, 1, 1),
    );

Widget _buildHarness({
  required ITurnosRepository turnosRepository,
  required IVeterinariosRepository veterinariosRepository,
  IListaEsperaRepository? listaEsperaRepository,
  Map<String, Mascota> mascotas = const {},
  Usuario? usuario,
  DateTime? ahora,
}) {
  final sesion = usuario == null
      ? sesionOverridesAdmin()
      : sesionOverrides(usuario: usuario);
  return ProviderScope(
    overrides: [
      ...sesion,
      turnosRepositoryProvider.overrideWithValue(turnosRepository),
      veterinariosRepositoryProvider.overrideWithValue(veterinariosRepository),
      veterinariosActivosDesdeUsuariosProvider
          .overrideWith((ref) => veterinariosRepository.getAll()),
      listaEsperaRepositoryProvider.overrideWithValue(
          listaEsperaRepository ?? _FakeListaEsperaRepository()),
      mascotaByIdProvider.overrideWith((ref, id) async => mascotas[id]),
      if (ahora != null) relojProvider.overrideWithValue(() => ahora),
    ],
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      home: const AgendaPage(),
    ),
  );
}

/// Harness con GoRouter para verificar la navegación al detalle (REQ-002).
Widget _buildRouterHarness({
  required ITurnosRepository turnosRepository,
  required IVeterinariosRepository veterinariosRepository,
}) {
  return ProviderScope(
    overrides: [
      ...sesionOverridesAdmin(),
      turnosRepositoryProvider.overrideWithValue(turnosRepository),
      veterinariosRepositoryProvider.overrideWithValue(veterinariosRepository),
      veterinariosActivosDesdeUsuariosProvider
          .overrideWith((ref) => veterinariosRepository.getAll()),
      listaEsperaRepositoryProvider
          .overrideWithValue(_FakeListaEsperaRepository()),
    ],
    child: MaterialApp.router(
      theme: AppTheme.darkTheme,
      routerConfig: GoRouter(
        initialLocation: '/agenda',
        routes: [
          GoRoute(
            path: '/agenda',
            builder: (_, __) => const AgendaPage(),
          ),
          GoRoute(
            path: '/agenda/:id',
            builder: (_, state) => Scaffold(
              body: Center(
                child: Text('detalle:${state.pathParameters['id']}'),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Harness con las rutas reales `/agenda` y `/agenda/:id` (páginas reales,
/// repos falsos) para verificar que una mutación en el detalle refresca la
/// agenda al volver, sin recarga manual (REQ-008).
Widget _buildAgendaDetalleHarness({
  required ITurnosRepository turnosRepository,
  required IVeterinariosRepository veterinariosRepository,
  Map<String, Mascota> mascotas = const {},
}) {
  return ProviderScope(
    overrides: [
      ...sesionOverridesAdmin(),
      turnosRepositoryProvider.overrideWithValue(turnosRepository),
      veterinariosRepositoryProvider.overrideWithValue(veterinariosRepository),
      veterinariosActivosDesdeUsuariosProvider
          .overrideWith((ref) => veterinariosRepository.getAll()),
      listaEsperaRepositoryProvider
          .overrideWithValue(_FakeListaEsperaRepository()),
      mascotaByIdProvider.overrideWith((ref, id) async => mascotas[id]),
    ],
    child: MaterialApp.router(
      theme: AppTheme.darkTheme,
      routerConfig: GoRouter(
        initialLocation: '/agenda',
        routes: [
          GoRoute(
            path: '/agenda',
            builder: (_, __) => const AgendaPage(),
          ),
          GoRoute(
            path: '/agenda/:id',
            builder: (_, state) =>
                TurnoDetailPage(turnoId: state.pathParameters['id']!),
          ),
        ],
      ),
    ),
  );
}

void main() {
  // Fecha fija de referencia (martes) para que el cálculo de rango
  // semanal/mensual sea determinístico sin depender del reloj real.
  final hoy = DateTime(2026, 10, 6, 10, 0);
  final manana = hoy.add(const Duration(days: 1));

  group('AgendaPage — vista diaria (default)', () {
    testWidgets('renderiza turnos agrupados por hora', (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository();
      repo.store['t1'] = _turno(id: 't1', veterinarioId: 'v1', inicio: hoy);

      await tester.pumpWidget(_buildHarness(
        turnosRepository: repo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
      ));
      // selectedDateProvider inicia en DateTime.now(), no en `hoy` fijo —
      // se navega explícitamente para alinear la vista con el turno sembrado.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lista_vista_diaria')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('franja_hora_10')),
          matching: find.text('Control general'),
        ),
        findsOneWidget,
      );
    });
  });

  group('AgendaPage — cambio de vista', () {
    testWidgets('vista semanal re-agrupa por día (mismo turno visible)',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository();
      repo.store['t1'] = _turno(id: 't1', veterinarioId: 'v1', inicio: hoy);

      await tester.pumpWidget(_buildHarness(
        turnosRepository: repo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      await tester.tap(find.text('Semanal'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('vista_semanal')), findsOneWidget);
      expect(find.text('Control general'), findsOneWidget);
    });

    testWidgets('vista mensual renderiza el grid', (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository();
      repo.store['t1'] = _turno(id: 't1', veterinarioId: 'v1', inicio: hoy);

      await tester.pumpWidget(_buildHarness(
        turnosRepository: repo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mensual'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('grid_vista_mensual')), findsOneWidget);
      expect(find.byKey(Key('celda_dia_${hoy.day}')), findsOneWidget);
    });
  });

  group('AgendaPage — navegación de fecha', () {
    testWidgets(
        'botón siguiente mueve selectedDateProvider y dispara nueva consulta',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository();
      repo.store['t1'] = _turno(id: 't1', veterinarioId: 'v1', inicio: hoy);
      repo.store['t2'] = _turno(
          id: 't2', veterinarioId: 'v1', inicio: manana, motivo: 'Vacuna');

      await tester.pumpWidget(_buildHarness(
        turnosRepository: repo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      expect(find.text('Control general'), findsOneWidget);
      expect(find.text('Vacuna'), findsNothing);

      await tester.tap(find.byKey(const Key('btn_periodo_siguiente')));
      await tester.pumpAndSettle();

      expect(find.text('Control general'), findsNothing);
      expect(find.text('Vacuna'), findsOneWidget);
    });
  });

  group('AgendaPage — filtro por veterinario', () {
    testWidgets('filtrar por un veterinario oculta turnos de otros',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository();
      repo.store['t1'] = _turno(
          id: 't1', veterinarioId: 'v1', inicio: hoy, motivo: 'Turno Ana');
      repo.store['t2'] = _turno(
        id: 't2',
        veterinarioId: 'v2',
        inicio: hoy.add(const Duration(hours: 2)),
        motivo: 'Turno Luis',
      );

      await tester.pumpWidget(_buildHarness(
        turnosRepository: repo,
        veterinariosRepository: _FakeVeterinariosRepository(
            [_vet('v1', 'Dra. Ana'), _vet('v2', 'Dr. Luis')]),
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      expect(find.text('Turno Ana'), findsOneWidget);
      expect(find.text('Turno Luis'), findsOneWidget);

      // Set directo del provider de filtro (mismo patrón que selectedDateProvider
      // arriba): evita depender de la interacción nativa del overlay del
      // DropdownButtonFormField, que no es el foco de este test — el foco es
      // el filtrado client-side que consume ese valor de provider.
      container.read(selectedVeterinarioIdProvider.notifier).state = 'v1';
      await tester.pumpAndSettle();

      expect(find.text('Turno Ana'), findsOneWidget);
      expect(find.text('Turno Luis'), findsNothing);
    });

    testWidgets('el veterinario logueado queda filtrado por defecto',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository();
      repo.store['t1'] = _turno(
          id: 't1', veterinarioId: 'v1', inicio: hoy, motivo: 'Turno propio');
      repo.store['t2'] = _turno(
        id: 't2',
        veterinarioId: 'v2',
        inicio: hoy.add(const Duration(hours: 2)),
        motivo: 'Turno ajeno',
      );

      await tester.pumpWidget(_buildHarness(
        turnosRepository: repo,
        veterinariosRepository: _FakeVeterinariosRepository([
          _vet('v1', 'Dra. Ana', usuarioId: 'u-vet'),
          _vet('v2', 'Dr. Luis'),
        ]),
        usuario: buildUsuario(
          id: 'u-vet',
          rol: RolUsuario.veterinario,
        ),
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      expect(container.read(selectedVeterinarioIdProvider), 'v1');
      expect(find.text('Turno propio'), findsOneWidget);
      expect(find.text('Turno ajeno'), findsNothing);
    });
  });

  group('AgendaPage — marcar Ausente genera propuesta (REQ-006 Esc.6.2)', () {
    testWidgets(
        'Confirmado → Ausente persiste, muestra la propuesta y NO promueve automáticamente',
        (tester) async {
      _ampliarViewport(tester);
      final turnosRepo = _FakeTurnosRepository();
      turnosRepo.store['t2'] = _turno(
        id: 't2',
        veterinarioId: 'v1',
        inicio: hoy,
        estado: TurnoEstado.confirmado,
        motivo: 'Control de seguimiento',
      );
      final candidata = ListaEsperaEntry(
        id: 'e-ausente',
        mascotaId: 'm-ausente',
        veterinarioId: 'v1',
        motivo: 'Vacuna pendiente',
        fechaSolicitud: DateTime(2026, 10, 5, 9, 0),
        estado: ListaEsperaEstado.esperando,
      );
      final listaRepo = _FakeListaEsperaRepository([candidata]);

      await tester.pumpWidget(_buildHarness(
        turnosRepository: turnosRepo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        listaEsperaRepository: listaRepo,
        ahora: hoy,
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_marcar_ausente_t2')));
      await tester.pumpAndSettle();

      // El turno quedó Ausente (estado terminal) y no se creó ningún turno nuevo.
      expect(turnosRepo.store['t2']!.estado, TurnoEstado.ausente);
      expect(turnosRepo.store.length, 1);
      // La propuesta aparece con la candidata del veterinario liberado.
      expect(find.byKey(const Key('lista_espera_panel')), findsOneWidget);
      expect(
          find.byKey(const Key('lista_espera_tile_e-ausente')), findsOneWidget);
      expect(find.text('Vacuna pendiente'), findsOneWidget);
      // Nada se promovió automáticamente (ADR-2).
      expect(listaRepo.promovidas, isEmpty);
      // Al ser estado terminal, el botón de marcar ausente ya no está disponible.
      expect(find.byKey(const Key('btn_marcar_ausente_t2')), findsNothing);
    });

    testWidgets('un turno Pendiente no ofrece la acción "Marcar ausente"',
        (tester) async {
      _ampliarViewport(tester);
      final turnosRepo = _FakeTurnosRepository();
      turnosRepo.store['t1'] = _turno(
        id: 't1',
        veterinarioId: 'v1',
        inicio: hoy,
        estado: TurnoEstado.pendiente,
      );

      await tester.pumpWidget(_buildHarness(
        turnosRepository: turnosRepo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('btn_marcar_ausente_t1')), findsNothing);
      expect(find.byKey(const Key('btn_cancelar_turno_t1')), findsOneWidget);
    });
  });

  group('AgendaPage — cards enriquecidas (REQ-006)', () {
    testWidgets('muestra el chip con el label del estado de cada turno',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository();
      repo.store['p'] = _turno(
        id: 'p',
        veterinarioId: 'v1',
        inicio: DateTime(2026, 10, 6, 9, 0),
        estado: TurnoEstado.pendiente,
      );
      repo.store['c'] = _turno(
        id: 'c',
        veterinarioId: 'v1',
        inicio: DateTime(2026, 10, 6, 10, 0),
        estado: TurnoEstado.confirmado,
      );
      repo.store['a'] = _turno(
        id: 'a',
        veterinarioId: 'v1',
        inicio: DateTime(2026, 10, 6, 11, 0),
        estado: TurnoEstado.atendido,
      );
      repo.store['x'] = _turno(
        id: 'x',
        veterinarioId: 'v1',
        inicio: DateTime(2026, 10, 6, 12, 0),
        estado: TurnoEstado.cancelado,
      );
      repo.store['u'] = _turno(
        id: 'u',
        veterinarioId: 'v1',
        inicio: DateTime(2026, 10, 6, 13, 0),
        estado: TurnoEstado.ausente,
      );

      await tester.pumpWidget(_buildHarness(
        turnosRepository: repo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('turno_card_p')),
          matching: find.text('Pendiente'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('turno_card_c')),
          matching: find.text('Confirmado'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('turno_card_a')),
          matching: find.text('Atendido'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('turno_card_x')),
          matching: find.text('Cancelado'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('turno_card_u')),
          matching: find.text('Ausente'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('muestra nombres de mascota y veterinario en la card',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository();
      repo.store['t1'] = _turno(id: 't1', veterinarioId: 'v1', inicio: hoy);

      await tester.pumpWidget(_buildHarness(
        turnosRepository: repo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        mascotas: {'m-t1': _mascota('m-t1', 'Firulais')},
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      final card = find.byKey(const Key('turno_card_t1'));
      expect(
        find.descendant(of: card, matching: find.textContaining('Firulais')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.textContaining('Dra. Ana')),
        findsOneWidget,
      );
    });

    testWidgets('usa el id como fallback cuando no hay mascota ni veterinario',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository();
      repo.store['t1'] = _turno(
        id: 't1',
        veterinarioId: 'v-inexistente',
        inicio: hoy,
      );

      await tester.pumpWidget(_buildHarness(
        turnosRepository: repo,
        veterinariosRepository: _FakeVeterinariosRepository([]),
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      final card = find.byKey(const Key('turno_card_t1'));
      expect(
        find.descendant(of: card, matching: find.textContaining('m-t1')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.textContaining('v-inexistente'),
        ),
        findsOneWidget,
      );
    });
  });

  group('AgendaPage — tap a detalle (REQ-002/REQ-006)', () {
    testWidgets('tocar una card navega a /agenda/:id', (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository();
      repo.store['t1'] = _turno(id: 't1', veterinarioId: 'v1', inicio: hoy);

      await tester.pumpWidget(_buildRouterHarness(
        turnosRepository: repo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('turno_card_t1')));
      await tester.pumpAndSettle();

      expect(find.text('detalle:t1'), findsOneWidget);
    });
  });

  group('AgendaPage — refresh tras mutación en el detalle (REQ-008)', () {
    testWidgets(
        'confirmar en el detalle actualiza la card al volver a la agenda',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository();
      repo.store['t1'] = _turno(
        id: 't1',
        veterinarioId: 'v1',
        inicio: hoy,
        estado: TurnoEstado.pendiente,
      );

      await tester.pumpWidget(_buildAgendaDetalleHarness(
        turnosRepository: repo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        mascotas: {'m-t1': _mascota('m-t1', 'Firulais')},
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      final card = find.byKey(const Key('turno_card_t1'));
      expect(
        find.descendant(of: card, matching: find.text('Pendiente')),
        findsOneWidget,
      );

      await tester.tap(card);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('btn_confirmar_turno')));
      await tester.tap(find.byKey(const Key('btn_confirmar_turno')));
      await tester.pumpAndSettle();
      expect(repo.store['t1']!.estado, TurnoEstado.confirmado);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('turno_card_t1')),
          matching: find.text('Confirmado'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('turno_card_t1')),
          matching: find.text('Pendiente'),
        ),
        findsNothing,
      );
    });
  });

  group('AgendaPage — Badge de lista de espera', () {
    ListaEsperaEntry candidata(String id, String motivo, DateTime fecha) =>
        ListaEsperaEntry(
          id: id,
          mascotaId: 'm-$id',
          veterinarioId: 'v1',
          motivo: motivo,
          fechaSolicitud: fecha,
          estado: ListaEsperaEstado.esperando,
        );

    testWidgets(
        'muestra el count correcto y visible cuando hay mascotas esperando',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository();
      repo.store['t1'] = _turno(id: 't1', veterinarioId: 'v1', inicio: hoy);
      final listaRepo = _FakeListaEsperaRepository([
        candidata('e1', 'Vacuna', DateTime(2026, 10, 5, 9, 0)),
        candidata('e2', 'Control', DateTime(2026, 10, 5, 10, 0)),
      ]);

      await tester.pumpWidget(_buildHarness(
        turnosRepository: repo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        listaEsperaRepository: listaRepo,
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      final badgeFinder = find.byKey(const Key('badge_lista_espera'));
      expect(badgeFinder, findsOneWidget);
      final badge = tester.widget<Badge>(badgeFinder);
      expect(badge.isLabelVisible, isTrue);
      expect(badge.label, isA<Text>());
      expect((badge.label! as Text).data, '2');
      expect(
        find.descendant(of: badgeFinder, matching: find.text('2')),
        findsOneWidget,
      );
    });

    testWidgets(
        'no se muestra visible cuando no hay mascotas esperando (contador 0)',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository();
      repo.store['t1'] = _turno(id: 't1', veterinarioId: 'v1', inicio: hoy);

      await tester.pumpWidget(_buildHarness(
        turnosRepository: repo,
        veterinariosRepository:
            _FakeVeterinariosRepository([_vet('v1', 'Dra. Ana')]),
        listaEsperaRepository: _FakeListaEsperaRepository(),
      ));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      final badgeFinder = find.byKey(const Key('badge_lista_espera'));
      expect(badgeFinder, findsOneWidget);
      final badge = tester.widget<Badge>(badgeFinder);
      expect(badge.isLabelVisible, isFalse);
      expect(
        find.descendant(of: badgeFinder, matching: find.text('0')),
        findsNothing,
      );
    });
  });

  group('AgendaPage — bloqueo de altas para veterinarios con lista de espera',
      () {
    Widget buildVetHarness(IListaEsperaRepository listaRepo) => _buildHarness(
          turnosRepository: _FakeTurnosRepository(),
          veterinariosRepository: _FakeVeterinariosRepository([
            _vet('v1', 'Dra. Ana', usuarioId: 'u-vet'),
          ]),
          listaEsperaRepository: listaRepo,
          usuario: buildUsuario(id: 'u-vet', rol: RolUsuario.veterinario),
          ahora: hoy,
        );

    testWidgets('muestra banner y deshabilita FAB y franjas vacías',
        (tester) async {
      _ampliarViewport(tester);
      final listaRepo = _FakeListaEsperaRepository([
        ListaEsperaEntry(
          id: 'e-vet',
          mascotaId: 'm-e-vet',
          veterinarioId: 'v1',
          motivo: 'Vacuna pendiente',
          fechaSolicitud: DateTime(2026, 10, 5, 9, 0),
          estado: ListaEsperaEstado.esperando,
        ),
      ]);

      await tester.pumpWidget(buildVetHarness(listaRepo));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('banner_lista_espera_vet')), findsOneWidget);
      final fab = tester.widget<FloatingActionButton>(
        find.byKey(const Key('fab_nuevo_turno')),
      );
      expect(fab.onPressed, isNull);
      final franja = tester.widget<ListTile>(
        find.byKey(const Key('franja_hora_10')),
      );
      expect(franja.onTap, isNull);
    });

    testWidgets('sin candidatos el veterinario puede cargar turnos',
        (tester) async {
      _ampliarViewport(tester);

      await tester.pumpWidget(
        buildVetHarness(_FakeListaEsperaRepository()),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaPage)),
      );
      container.read(selectedDateProvider.notifier).state = hoy;
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('banner_lista_espera_vet')),
        findsNothing,
      );
      final fab = tester.widget<FloatingActionButton>(
        find.byKey(const Key('fab_nuevo_turno')),
      );
      expect(fab.onPressed, isNotNull);
      final franja = tester.widget<ListTile>(
        find.byKey(const Key('franja_hora_10')),
      );
      expect(franja.onTap, isNotNull);
    });
  });
}
