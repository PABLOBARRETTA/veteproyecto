import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/turnos/application/models/promocion_propuesta.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_estado.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/promote_lista_espera_entry_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/lista_espera_panel.dart';

/// Stubs mínimos solo para satisfacer el constructor del caso de uso real;
/// el fake de abajo sobreescribe `call` y nunca llega a usarlos.
class _StubListaEsperaRepository implements IListaEsperaRepository {
  @override
  Future<void> create(ListaEsperaEntry entry) async {}
  @override
  Future<void> update(ListaEsperaEntry entry) async {}
  @override
  Future<ListaEsperaEntry?> getById(String id) async => null;
  @override
  Future<List<ListaEsperaEntry>> getCandidatos({String? veterinarioId}) async => [];
  @override
  Future<void> marcarPromovida(String id) async {}
  @override
  Future<void> cancelar(String id) async {}
}

class _StubTurnosRepository implements ITurnosRepository {
  @override
  Future<void> create(Turno turno) async {}
  @override
  Future<Turno?> getById(String id) async => null;
  @override
  Future<List<Turno>> getTurnosByRangoFecha(DateTime inicio, DateTime fin) async => [];
  @override
  Future<List<Turno>> getTurnosByVeterinario(String veterinarioId) async => [];
  @override
  Future<List<Turno>> getTurnosByMascotaId(String mascotaId) async => [];
  @override
  Future<void> update(Turno turno) async {}
}

/// Fake que cuenta invocaciones reales del caso de uso (ADR-2, REQ-007):
/// el panel debe invocarlo UNA sola vez por confirmación explícita del
/// operador y NUNCA automáticamente.
class _FakePromoteUseCase extends PromoteListaEsperaEntryUseCase {
  int callCount = 0;
  Object? errorToThrow;
  ({String entryId, String veterinarioId, DateTime inicio, DateTime fin})? lastCall;

  _FakePromoteUseCase()
      : super(
          _StubListaEsperaRepository(),
          _StubTurnosRepository(),
          ValidateTurnoOverlapUseCase(),
        );

  @override
  Future<Turno> call({
    required String listaEsperaEntryId,
    required String veterinarioId,
    required DateTime fechaHoraInicio,
    required DateTime fechaHoraFin,
    int bufferMinutes = 0,
  }) async {
    callCount++;
    lastCall = (
      entryId: listaEsperaEntryId,
      veterinarioId: veterinarioId,
      inicio: fechaHoraInicio,
      fin: fechaHoraFin,
    );
    final error = errorToThrow;
    if (error != null) throw error;
    return Turno(
      id: 'turno-promovido',
      mascotaId: 'm1',
      veterinarioId: veterinarioId,
      fechaHoraInicio: fechaHoraInicio,
      fechaHoraFin: fechaHoraFin,
      estado: TurnoEstado.pendiente,
      motivo: 'Promovido desde lista de espera',
      fechaAlta: DateTime(2026, 1, 1),
    );
  }
}

final _turnoLiberado = Turno(
  id: 't-liberado',
  mascotaId: 'm0',
  veterinarioId: 'v1',
  fechaHoraInicio: DateTime(2026, 10, 6, 10, 0),
  fechaHoraFin: DateTime(2026, 10, 6, 11, 0),
  estado: TurnoEstado.cancelado,
  motivo: 'Turno cancelado',
  fechaAlta: DateTime(2026, 1, 1),
);

ListaEsperaEntry _entry(String id, {required DateTime solicitud, String? veterinarioId}) {
  return ListaEsperaEntry(
    id: id,
    mascotaId: 'mascota-$id',
    veterinarioId: veterinarioId,
    motivo: 'Motivo $id',
    fechaSolicitud: solicitud,
    estado: ListaEsperaEstado.esperando,
  );
}

/// Candidatos en orden FIFO por fechaSolicitud ASC (contrato de
/// IListaEsperaRepository.getCandidatos, preservado por la propuesta).
PromocionPropuesta _propuesta({List<ListaEsperaEntry>? candidatos}) {
  return PromocionPropuesta(
    turnoLiberado: _turnoLiberado,
    candidatos: candidatos ??
        [
          _entry('e1', solicitud: DateTime(2026, 10, 1, 9, 0), veterinarioId: 'v1'),
          _entry('e2', solicitud: DateTime(2026, 10, 2, 9, 0)),
        ],
    generadaEn: DateTime(2026, 10, 6, 11, 5),
  );
}

Widget _buildHarness({
  required _FakePromoteUseCase useCase,
  PromocionPropuesta? propuestaInicial,
}) {
  return ProviderScope(
    overrides: [
      promoteListaEsperaEntryUseCaseProvider.overrideWithValue(useCase),
      promocionesDisponiblesProvider.overrideWith(
        (ref) => Stream.value(
          propuestaInicial == null
              ? const <PromocionPropuesta>[]
              : [propuestaInicial],
        ),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(body: SingleChildScrollView(child: ListaEsperaPanel())),
    ),
  );
}

Future<void> _abrirDialogoPromover(WidgetTester tester, String entryId) async {
  await tester.tap(find.byKey(Key('btn_promover_$entryId')));
  await tester.pumpAndSettle();
}

void main() {
  group('ListaEsperaPanel — visibilidad de la propuesta', () {
    testWidgets('sin propuesta activa no renderiza el panel', (tester) async {
      await tester.pumpWidget(_buildHarness(useCase: _FakePromoteUseCase()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lista_espera_panel')), findsNothing);
    });

    testWidgets('muestra los candidatos de la propuesta activa en orden FIFO',
        (tester) async {
      await tester.pumpWidget(_buildHarness(
        useCase: _FakePromoteUseCase(),
        propuestaInicial: _propuesta(),
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lista_espera_panel')), findsOneWidget);
      final tiles =
          tester.widgetList<ListaEsperaTile>(find.byType(ListaEsperaTile)).toList();
      expect(tiles.map((t) => t.candidato.id).toList(), ['e1', 'e2']);
    });

    testWidgets('nunca invoca el caso de uso automáticamente al mostrarse (ADR-2)',
        (tester) async {
      final useCase = _FakePromoteUseCase();
      await tester.pumpWidget(_buildHarness(
        useCase: useCase,
        propuestaInicial: _propuesta(),
      ));
      await tester.pumpAndSettle();

      expect(useCase.callCount, 0);
    });
  });

  group('ListaEsperaPanel — diálogo de confirmación de promoción', () {
    testWidgets('Promover abre el diálogo sin invocar todavía el caso de uso',
        (tester) async {
      final useCase = _FakePromoteUseCase();
      await tester.pumpWidget(_buildHarness(
        useCase: useCase,
        propuestaInicial: _propuesta(),
      ));
      await tester.pumpAndSettle();

      await _abrirDialogoPromover(tester, 'e1');

      expect(find.byKey(const Key('dialogo_confirmar_promocion')), findsOneWidget);
      expect(useCase.callCount, 0);
    });

    testWidgets('confirmar invoca el caso de uso exactamente una vez con los datos del hueco',
        (tester) async {
      final useCase = _FakePromoteUseCase();
      await tester.pumpWidget(_buildHarness(
        useCase: useCase,
        propuestaInicial: _propuesta(),
      ));
      await tester.pumpAndSettle();

      await _abrirDialogoPromover(tester, 'e1');
      await tester.tap(find.byKey(const Key('btn_confirmar_promocion')));
      await tester.pumpAndSettle();

      expect(useCase.callCount, 1);
      expect(useCase.lastCall!.entryId, 'e1');
      expect(useCase.lastCall!.veterinarioId, 'v1');
      expect(useCase.lastCall!.inicio, _turnoLiberado.fechaHoraInicio);
      expect(useCase.lastCall!.fin, _turnoLiberado.fechaHoraFin);
      // Tras el éxito, se oculta localmente y el panel desaparece.
      expect(find.byKey(const Key('lista_espera_panel')), findsNothing);
    });

    testWidgets('cancelar el diálogo no invoca el caso de uso y mantiene la propuesta',
        (tester) async {
      final useCase = _FakePromoteUseCase();
      await tester.pumpWidget(_buildHarness(
        useCase: useCase,
        propuestaInicial: _propuesta(),
      ));
      await tester.pumpAndSettle();

      await _abrirDialogoPromover(tester, 'e1');
      await tester.tap(find.byKey(const Key('btn_cancelar_promocion')));
      await tester.pumpAndSettle();

      expect(useCase.callCount, 0);
      expect(find.byKey(const Key('lista_espera_panel')), findsOneWidget);
      expect(find.byKey(const Key('lista_espera_tile_e1')), findsOneWidget);
    });
  });

  group('ListaEsperaPanel — descarte manual y errores', () {
    testWidgets('descartar manualmente limpia la propuesta sin invocar el caso de uso',
        (tester) async {
      final useCase = _FakePromoteUseCase();
      await tester.pumpWidget(_buildHarness(
        useCase: useCase,
        propuestaInicial: _propuesta(),
      ));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(Key('btn_descartar_propuesta_${_turnoLiberado.id}')),
      );
      await tester.pumpAndSettle();

      expect(useCase.callCount, 0);
      expect(find.byKey(const Key('lista_espera_panel')), findsNothing);
    });

    testWidgets(
        'TurnoOverlapException muestra error visible y mantiene la propuesta (Esc.7.2)',
        (tester) async {
      final useCase = _FakePromoteUseCase()
        ..errorToThrow = TurnoOverlapException('El slot liberado ya no está disponible');
      await tester.pumpWidget(_buildHarness(
        useCase: useCase,
        propuestaInicial: _propuesta(),
      ));
      await tester.pumpAndSettle();

      await _abrirDialogoPromover(tester, 'e1');
      await tester.tap(find.byKey(const Key('btn_confirmar_promocion')));
      await tester.pumpAndSettle();

      expect(useCase.callCount, 1);
      expect(
        find.byKey(Key('lista_espera_error_${_turnoLiberado.id}')),
        findsOneWidget,
      );
      expect(
        find.text('El slot liberado ya no está disponible'),
        findsOneWidget,
      );
      // La propuesta NO se consume: la entrada sigue como candidata (Esc.7.2).
      expect(find.byKey(const Key('lista_espera_panel')), findsOneWidget);
      expect(find.byKey(const Key('lista_espera_tile_e1')), findsOneWidget);
    });
  });
}