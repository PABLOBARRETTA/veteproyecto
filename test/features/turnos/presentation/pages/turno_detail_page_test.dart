import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/core/ui/widgets/vete_chip.dart';
import 'package:veteproyecto/core/utils/date_formatters.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/confirm_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/turno_detail_page.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/turno_form_page.dart';

/// Fake en memoria de [ITurnosRepository] (mismo patrón que
/// `agenda_page_test.dart`): permite verificar la persistencia real de cada
/// mutación disparada desde el detalle.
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

/// Fuerza una transición inválida sin depender del estado renderizado
/// (REQ-003 Esc.3.3: el turno cambió entre el render y la acción).
class _FakeConfirmTurnoUseCase implements ConfirmTurnoUseCase {
  @override
  Future<Turno> call(String turnoId) async {
    throw InvalidTurnoTransitionException(
      TurnoEstado.cancelado,
      TurnoEstado.confirmado,
    );
  }
}

class _ListProbe extends StatelessWidget {
  final String detailPath;

  const _ListProbe({this.detailPath = '/agenda/t1'});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('lista'),
            ElevatedButton(
              onPressed: () => context.push(detailPath),
              child: const Text('abrir detalle'),
            ),
          ],
        ),
      ),
    );
  }
}

Veterinario _vet(String id, String nombre) => Veterinario(
      id: id,
      nombre: nombre,
      activo: true,
      fechaAlta: DateTime(2026, 1, 1),
    );

Mascota _mascota(String id, String nombre) => Mascota(
      id: id,
      nombre: nombre,
      especie: Especie.perro,
      sexo: Sexo.macho,
      propietarioId: 'p-1',
      fechaAlta: DateTime(2026, 1, 1),
    );

Turno _turno({
  String id = 't1',
  String mascotaId = 'm-t1',
  String veterinarioId = 'v1',
  DateTime? inicio,
  TurnoEstado estado = TurnoEstado.pendiente,
  String motivo = 'Control anual',
  String? observaciones = 'Sin novedad',
  DateTime? fechaAlta,
  DateTime? fechaUltimaModificacion,
}) {
  final start = inicio ?? DateTime(2026, 10, 6, 10, 0);
  return Turno(
    id: id,
    mascotaId: mascotaId,
    veterinarioId: veterinarioId,
    fechaHoraInicio: start,
    fechaHoraFin: start.add(const Duration(hours: 1)),
    estado: estado,
    motivo: motivo,
    observaciones: observaciones,
    fechaAlta: fechaAlta ?? DateTime(2026, 1, 1, 9, 0),
    fechaUltimaModificacion: fechaUltimaModificacion,
  );
}

List<Override> _overrides({
  required _FakeTurnosRepository turnosRepo,
  List<Veterinario> veterinarios = const [],
  List<Mascota> mascotas = const [],
}) =>
    [
      turnosRepositoryProvider.overrideWithValue(turnosRepo),
      veterinariosRepositoryProvider
          .overrideWithValue(_FakeVeterinariosRepository(veterinarios)),
      listaEsperaRepositoryProvider
          .overrideWithValue(_FakeListaEsperaRepository()),
      mascotaByIdProvider.overrideWith(
        (ref, id) async => mascotas.where((m) => m.id == id).firstOrNull,
      ),
    ];

Widget _buildPage({
  required List<Override> overrides,
  String initialLocation = '/agenda/t1',
  String listDetailPath = '/agenda/t1',
}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(
      theme: AppTheme.darkTheme,
      routerConfig: GoRouter(
        initialLocation: initialLocation,
        routes: [
          GoRoute(
            path: '/agenda',
            builder: (_, __) => _ListProbe(detailPath: listDetailPath),
          ),
          GoRoute(
            path: '/agenda/:id',
            builder: (_, state) =>
                TurnoDetailPage(turnoId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/consultas/nueva',
            builder: (_, state) => Scaffold(
              body: Center(child: Text('consulta:${state.extra}')),
            ),
          ),
        ],
      ),
    ),
  );
}

void _ampliarViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('TurnoDetailPage — datos (REQ-002)', () {
    testWidgets(
        'muestra mascota, veterinario, estado, horario, motivo, '
        'observaciones y auditoría', (tester) async {
      _ampliarViewport(tester);
      final turno = _turno(
        estado: TurnoEstado.confirmado,
        observaciones: 'Sin novedad',
        fechaAlta: DateTime(2026, 1, 1, 9, 0),
        fechaUltimaModificacion: DateTime(2026, 1, 2, 10, 30),
      );
      final repo = _FakeTurnosRepository()..store['t1'] = turno;

      await tester.pumpWidget(_buildPage(
        overrides: _overrides(
          turnosRepo: repo,
          veterinarios: [_vet('v1', 'Dra. Ana')],
          mascotas: [_mascota('m-t1', 'Firulais')],
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.textContaining('Firulais'), findsOneWidget);
      expect(find.textContaining('Dra. Ana'), findsOneWidget);
      expect(find.text('Control anual'), findsOneWidget);
      expect(find.text('Sin novedad'), findsOneWidget);
      expect(
        find.textContaining(
          DateFormatters.formatDateTime(turno.fechaHoraInicio),
        ),
        findsOneWidget,
      );
      expect(
        find.text(DateFormatters.formatDateTime(turno.fechaAlta)),
        findsOneWidget,
      );
      expect(
        find.text(
          DateFormatters.formatDateTime(turno.fechaUltimaModificacion!),
        ),
        findsOneWidget,
      );

      final chip =
          tester.widget<VeteChip>(find.byKey(const Key('turno_estado_chip')));
      expect(chip.label, 'Confirmado');
      expect(chip.type, ChipType.info);
    });

    testWidgets('muestra "Sin observaciones" cuando la observación es nula',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository()
        ..store['t1'] = _turno(observaciones: null);

      await tester.pumpWidget(_buildPage(
        overrides: _overrides(turnosRepo: repo),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Sin observaciones'), findsOneWidget);
    });
  });

  group('TurnoDetailPage — acciones por estado (REQ-005)', () {
    testWidgets('pendiente ofrece Confirmar y Cancelar, no las demás',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository()
        ..store['t1'] = _turno(estado: TurnoEstado.pendiente);

      await tester.pumpWidget(_buildPage(
        overrides: _overrides(turnosRepo: repo),
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('btn_confirmar_turno')), findsOneWidget);
      expect(find.byKey(const Key('btn_cancelar_turno')), findsOneWidget);
      expect(find.byKey(const Key('btn_marcar_atendido')), findsNothing);
      expect(find.byKey(const Key('btn_marcar_ausente')), findsNothing);
      expect(find.byKey(const Key('btn_reprogramar_turno')), findsNothing);
    });

    testWidgets(
        'confirmado ofrece Marcar atendido, Marcar ausente, Cancelar y Reprogramar',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository()
        ..store['t1'] = _turno(estado: TurnoEstado.confirmado);

      await tester.pumpWidget(_buildPage(
        overrides: _overrides(turnosRepo: repo),
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('btn_marcar_atendido')), findsOneWidget);
      expect(find.byKey(const Key('btn_marcar_ausente')), findsOneWidget);
      expect(find.byKey(const Key('btn_cancelar_turno')), findsOneWidget);
      expect(find.byKey(const Key('btn_reprogramar_turno')), findsOneWidget);
      expect(find.byKey(const Key('btn_confirmar_turno')), findsNothing);
    });

    for (final estado in [
      TurnoEstado.cancelado,
      TurnoEstado.atendido,
      TurnoEstado.ausente,
    ]) {
      testWidgets('el estado terminal ${estado.label} no ofrece acciones',
          (tester) async {
        _ampliarViewport(tester);
        final repo = _FakeTurnosRepository()
          ..store['t1'] = _turno(estado: estado);

        await tester.pumpWidget(_buildPage(
          overrides: _overrides(turnosRepo: repo),
        ));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('btn_confirmar_turno')), findsNothing);
        expect(find.byKey(const Key('btn_cancelar_turno')), findsNothing);
        expect(find.byKey(const Key('btn_marcar_atendido')), findsNothing);
        expect(find.byKey(const Key('btn_marcar_ausente')), findsNothing);
        expect(find.byKey(const Key('btn_reprogramar_turno')), findsNothing);
      });
    }
  });

  group('TurnoDetailPage — turno inexistente (REQ-002)', () {
    testWidgets('muestra "Turno no encontrado" y permite volver a la agenda',
        (tester) async {
      final repo = _FakeTurnosRepository();

      await tester.pumpWidget(_buildPage(
        overrides: _overrides(turnosRepo: repo),
        initialLocation: '/agenda',
        listDetailPath: '/agenda/missing',
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('abrir detalle'));
      await tester.pumpAndSettle();

      expect(find.text('Turno no encontrado'), findsOneWidget);

      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();

      expect(find.text('lista'), findsOneWidget);
    });
  });

  group('TurnoDetailPage — confirmar (REQ-003)', () {
    testWidgets('Confirmar persiste la transición y actualiza el detalle',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository()
        ..store['t1'] = _turno(estado: TurnoEstado.pendiente);

      await tester.pumpWidget(_buildPage(
        overrides: _overrides(turnosRepo: repo),
      ));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('btn_confirmar_turno')));
      await tester.tap(find.byKey(const Key('btn_confirmar_turno')));
      await tester.pumpAndSettle();

      expect(repo.store['t1']!.estado, TurnoEstado.confirmado);
      final chip =
          tester.widget<VeteChip>(find.byKey(const Key('turno_estado_chip')));
      expect(chip.label, 'Confirmado');
      expect(find.byKey(const Key('btn_confirmar_turno')), findsNothing);
      expect(find.byKey(const Key('btn_marcar_atendido')), findsOneWidget);
    });

    testWidgets('una transición inválida muestra error y no cambia el turno',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository()
        ..store['t1'] = _turno(estado: TurnoEstado.pendiente);

      await tester.pumpWidget(_buildPage(
        overrides: [
          ..._overrides(turnosRepo: repo),
          confirmTurnoUseCaseProvider
              .overrideWith((ref) => _FakeConfirmTurnoUseCase()),
        ],
      ));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('btn_confirmar_turno')));
      await tester.tap(find.byKey(const Key('btn_confirmar_turno')));
      await tester.pumpAndSettle();

      expect(find.textContaining('No se pudo confirmar'), findsOneWidget);
      expect(repo.store['t1']!.estado, TurnoEstado.pendiente);
    });
  });

  group('TurnoDetailPage — marcar atendido y derivación (REQ-004)', () {
    testWidgets(
        'Marcar atendido persiste y la derivación aceptada navega a la '
        'consulta con el mascotaId', (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository()
        ..store['t1'] = _turno(estado: TurnoEstado.confirmado);

      await tester.pumpWidget(_buildPage(
        overrides: _overrides(turnosRepo: repo),
      ));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('btn_marcar_atendido')));
      await tester.tap(find.byKey(const Key('btn_marcar_atendido')));
      await tester.pumpAndSettle();

      expect(repo.store['t1']!.estado, TurnoEstado.atendido);
      expect(find.text('Turno atendido'), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_derivacion_aceptar')));
      await tester.pumpAndSettle();

      expect(find.text('consulta:m-t1'), findsOneWidget);
    });

    testWidgets('rechazar la derivación no navega ni altera el estado atendido',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository()
        ..store['t1'] = _turno(estado: TurnoEstado.confirmado);

      await tester.pumpWidget(_buildPage(
        overrides: _overrides(turnosRepo: repo),
      ));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('btn_marcar_atendido')));
      await tester.tap(find.byKey(const Key('btn_marcar_atendido')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_derivacion_rechazar')));
      await tester.pumpAndSettle();

      expect(repo.store['t1']!.estado, TurnoEstado.atendido);
      expect(find.byType(TurnoDetailPage), findsOneWidget);
      expect(find.text('consulta:m-t1'), findsNothing);
    });
  });

  group('TurnoDetailPage — reprogramar (REQ-005)', () {
    testWidgets('abre TurnoFormPage en modo edición con el turno precargado',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository()
        ..store['t1'] = _turno(estado: TurnoEstado.confirmado);

      await tester.pumpWidget(_buildPage(
        overrides: _overrides(
          turnosRepo: repo,
          veterinarios: [_vet('v1', 'Dra. Ana')],
          mascotas: [_mascota('m-t1', 'Firulais')],
        ),
      ));
      await tester.pumpAndSettle();

      await tester
          .ensureVisible(find.byKey(const Key('btn_reprogramar_turno')));
      await tester.tap(find.byKey(const Key('btn_reprogramar_turno')));
      await tester.pumpAndSettle();

      expect(find.byType(TurnoFormPage), findsOneWidget);
      final form = tester.widget<TurnoFormPage>(find.byType(TurnoFormPage));
      expect(form.existingTurno?.id, 't1');
      expect(find.text('Editar Turno'), findsOneWidget);
    });
  });

  group('TurnoDetailPage — cancelar y ausente (REQ-003/REQ-004)', () {
    testWidgets('Cancelar persiste el estado cancelado y quita las acciones',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository()
        ..store['t1'] = _turno(estado: TurnoEstado.pendiente);

      await tester.pumpWidget(_buildPage(
        overrides: _overrides(turnosRepo: repo),
      ));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('btn_cancelar_turno')));
      await tester.tap(find.byKey(const Key('btn_cancelar_turno')));
      await tester.pumpAndSettle();

      expect(repo.store['t1']!.estado, TurnoEstado.cancelado);
      final chip =
          tester.widget<VeteChip>(find.byKey(const Key('turno_estado_chip')));
      expect(chip.label, 'Cancelado');
      expect(find.byKey(const Key('btn_cancelar_turno')), findsNothing);
    });

    testWidgets('Marcar ausente persiste el estado y quita las acciones',
        (tester) async {
      _ampliarViewport(tester);
      final repo = _FakeTurnosRepository()
        ..store['t1'] = _turno(estado: TurnoEstado.confirmado);

      await tester.pumpWidget(_buildPage(
        overrides: _overrides(turnosRepo: repo),
      ));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('btn_marcar_ausente')));
      await tester.tap(find.byKey(const Key('btn_marcar_ausente')));
      await tester.pumpAndSettle();

      expect(repo.store['t1']!.estado, TurnoEstado.ausente);
      final chip =
          tester.widget<VeteChip>(find.byKey(const Key('turno_estado_chip')));
      expect(chip.label, 'Ausente');
      expect(find.byKey(const Key('btn_marcar_ausente')), findsNothing);
    });
  });
}
