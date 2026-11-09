import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/mark_turno_ausente_usecase.dart';

/// Fake en memoria de [ITurnosRepository], mismo patrón que
/// `test/features/turnos/domain/usecases/cancel_turno_usecase_test.dart`.
class _FakeTurnosRepository implements ITurnosRepository {
  final Map<String, Turno> store = {};

  int get turnosCreados => store.length;

  @override
  Future<void> create(Turno turno) async {
    store[turno.id] = turno;
  }

  @override
  Future<Turno?> getById(String id) async => store[id];

  @override
  Future<List<Turno>> getTurnosByRangoFecha(DateTime inicio, DateTime fin) async {
    return store.values
        .where((t) => t.fechaHoraInicio.isBefore(fin) && inicio.isBefore(t.fechaHoraFin))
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
  Future<void> update(Turno turno) async {
    store[turno.id] = turno;
  }
}

/// Fake en memoria de [IListaEsperaRepository]: devuelve los candidatos
/// sembrados, registra con qué `veterinarioId` se consultó y las entries
/// promovidas — para probar que marcar Ausente NUNCA promueve (REQ-006).
class _FakeListaEsperaRepository implements IListaEsperaRepository {
  final List<ListaEsperaEntry> candidatos;
  String? ultimoVeterinarioIdConsultado;
  final List<String> promovidas = [];

  _FakeListaEsperaRepository([this.candidatos = const []]);

  @override
  Future<List<ListaEsperaEntry>> getCandidatos({String? veterinarioId}) async {
    ultimoVeterinarioIdConsultado = veterinarioId;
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
  Future<void> marcarPromovida(String id) async => promovidas.add(id);

  @override
  Future<void> cancelar(String id) async {}
}

void main() {
  late _FakeTurnosRepository turnosRepository;
  late _FakeListaEsperaRepository listaEsperaRepository;
  late MarkTurnoAusenteUseCase useCase;

  setUp(() {
    turnosRepository = _FakeTurnosRepository();
    listaEsperaRepository = _FakeListaEsperaRepository();
    useCase = MarkTurnoAusenteUseCase(turnosRepository, listaEsperaRepository);
  });

  final dia = DateTime(2026, 5, 1);

  Future<Turno> crearTurno({
    required String veterinarioId,
    required Duration desde,
    required Duration hasta,
    TurnoEstado estado = TurnoEstado.confirmado,
    String mascotaId = 'm1',
  }) async {
    final turno = Turno.create(
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      fechaHoraInicio: dia.add(desde),
      fechaHoraFin: dia.add(hasta),
      motivo: 'Control',
      estado: estado,
    );
    await turnosRepository.create(turno);
    return turno;
  }

  group('MarkTurnoAusenteUseCase — REQ-006 Esc.6.2 (Confirmado → Ausente)', () {
    test('cambia el estado a Ausente y persiste el turno', () async {
      final t2 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 9),
        hasta: const Duration(minutes: 30, hours: 9),
      );

      final resultado = await useCase.call(t2.id);

      expect(resultado.turnoAusente.estado, TurnoEstado.ausente);
      final persisted = await turnosRepository.getById(t2.id);
      expect(persisted!.estado, TurnoEstado.ausente);
    });

    test('genera la propuesta con el hueco liberado y los candidatos compatibles',
        () async {
      final t2 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 9),
        hasta: const Duration(minutes: 30, hours: 9),
      );
      final l2 = ListaEsperaEntry.create(
        mascotaId: 'm2',
        veterinarioId: 'V1',
        motivo: 'Vacuna anual',
      );
      listaEsperaRepository = _FakeListaEsperaRepository([l2]);
      useCase = MarkTurnoAusenteUseCase(turnosRepository, listaEsperaRepository);

      final resultado = await useCase.call(t2.id);

      expect(listaEsperaRepository.ultimoVeterinarioIdConsultado, 'V1');
      expect(resultado.promocionPropuesta, isNotNull);
      expect(resultado.promocionPropuesta!.turnoLiberado.id, t2.id);
      expect(
        resultado.promocionPropuesta!.turnoLiberado.estado,
        TurnoEstado.ausente,
      );
      expect(resultado.promocionPropuesta!.candidatos, [l2]);
    });

    test('NO crea un Turno nuevo ni marca promovida ninguna entry (ADR-2)',
        () async {
      final t2 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 9),
        hasta: const Duration(minutes: 30, hours: 9),
      );
      final l2 = ListaEsperaEntry.create(
        mascotaId: 'm2',
        veterinarioId: 'V1',
        motivo: 'Vacuna anual',
      );
      listaEsperaRepository = _FakeListaEsperaRepository([l2]);
      useCase = MarkTurnoAusenteUseCase(turnosRepository, listaEsperaRepository);

      await useCase.call(t2.id);

      expect(turnosRepository.turnosCreados, 1);
      expect(listaEsperaRepository.promovidas, isEmpty);
    });

    test('sin candidatos disponibles no genera propuesta', () async {
      final t2 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 9),
        hasta: const Duration(minutes: 30, hours: 9),
      );

      final resultado = await useCase.call(t2.id);

      expect(resultado.promocionPropuesta, isNull);
    });

    test('solo propone candidatos del mismo veterinario o sin preferencia',
        () async {
      final t2 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 9),
        hasta: const Duration(minutes: 30, hours: 9),
      );
      final deOtroVeterinario = ListaEsperaEntry.create(
        mascotaId: 'm2',
        veterinarioId: 'V2',
        motivo: 'Vacuna de otro veterinario',
      );
      final sinPreferencia = ListaEsperaEntry.create(
        mascotaId: 'm3',
        motivo: 'Control sin preferencia',
      );
      listaEsperaRepository = _FakeListaEsperaRepository(
        [deOtroVeterinario, sinPreferencia],
      );
      useCase = MarkTurnoAusenteUseCase(turnosRepository, listaEsperaRepository);

      final resultado = await useCase.call(t2.id);

      expect(resultado.promocionPropuesta, isNotNull);
      expect(resultado.promocionPropuesta!.candidatos, [sinPreferencia]);
    });
  });

  group('MarkTurnoAusenteUseCase — turno inexistente', () {
    test('lanza TurnoNotFoundException', () async {
      expect(
        () => useCase.call('T-NO-EXISTE'),
        throwsA(isA<TurnoNotFoundException>()),
      );
    });
  });

  group('MarkTurnoAusenteUseCase — transiciones inválidas (REQ-004)', () {
    for (final estado in [
      TurnoEstado.pendiente,
      TurnoEstado.cancelado,
      TurnoEstado.atendido,
      TurnoEstado.ausente,
    ]) {
      test('lanza InvalidTurnoTransitionException desde ${estado.name} y conserva el estado',
          () async {
        final t = await crearTurno(
          veterinarioId: 'V1',
          desde: const Duration(hours: 9),
          hasta: const Duration(minutes: 30, hours: 9),
          estado: estado,
        );

        expect(
          () => useCase.call(t.id),
          throwsA(isA<InvalidTurnoTransitionException>()),
        );

        final persisted = await turnosRepository.getById(t.id);
        expect(persisted!.estado, estado);
        expect(turnosRepository.turnosCreados, 1);
      });
    }
  });
}
