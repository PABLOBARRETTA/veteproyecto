import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/cancel_turno_usecase.dart';

/// Fake en memoria de [ITurnosRepository], mismo patrón que
/// `test/features/turnos/domain/usecases/reschedule_turno_usecase_test.dart`.
class _FakeTurnosRepository implements ITurnosRepository {
  final Map<String, Turno> _store = {};

  @override
  Future<void> create(Turno turno) async {
    _store[turno.id] = turno;
  }

  @override
  Future<Turno?> getById(String id) async => _store[id];

  @override
  Future<List<Turno>> getTurnosByRangoFecha(DateTime inicio, DateTime fin) async {
    return _store.values
        .where((t) => t.fechaHoraInicio.isBefore(fin) && inicio.isBefore(t.fechaHoraFin))
        .toList();
  }

  @override
  Future<List<Turno>> getTurnosByVeterinario(String veterinarioId) async {
    return _store.values.where((t) => t.veterinarioId == veterinarioId).toList();
  }

  @override
  Future<List<Turno>> getTurnosByMascotaId(String mascotaId) async {
    return _store.values.where((t) => t.mascotaId == mascotaId).toList();
  }

  @override
  Future<void> update(Turno turno) async {
    _store[turno.id] = turno;
  }
}

/// Fake en memoria de [IListaEsperaRepository]: devuelve los candidatos
/// sembrados y registra con qué `veterinarioId` se consultó (REQ-006).
class _FakeListaEsperaRepository implements IListaEsperaRepository {
  final List<ListaEsperaEntry> candidatos;
  String? ultimoVeterinarioIdConsultado;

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
  Future<void> marcarPromovida(String id) async {}
  @override
  Future<void> cancelar(String id) async {}
}

void main() {
  late _FakeTurnosRepository turnosRepository;
  late _FakeListaEsperaRepository listaEsperaRepository;
  late CancelTurnoUseCase useCase;

  setUp(() {
    turnosRepository = _FakeTurnosRepository();
    listaEsperaRepository = _FakeListaEsperaRepository();
    useCase = CancelTurnoUseCase(turnosRepository, listaEsperaRepository);
  });

  final dia = DateTime(2026, 5, 1);

  Future<Turno> crearTurno({
    required String veterinarioId,
    required Duration desde,
    required Duration hasta,
    TurnoEstado estado = TurnoEstado.pendiente,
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

  group('CancelTurnoUseCase — Esc.3.1 cancelación válida desde Pendiente', () {
    test('cambia el estado a Cancelado y persiste', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
      );

      final resultado = await useCase.call(t1.id);
      final cancelado = resultado.turnoCancelado;

      expect(cancelado.estado, TurnoEstado.cancelado);
      final persisted = await turnosRepository.getById(t1.id);
      expect(persisted!.estado, TurnoEstado.cancelado);
    });

    test('identifica el espacio de agenda liberado (veterinarioId + rango de fechas)', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
      );

      final resultado = await useCase.call(t1.id);
      final cancelado = resultado.turnoCancelado;

      expect(cancelado.veterinarioId, 'V1');
      expect(cancelado.fechaHoraInicio, dia.add(const Duration(hours: 10)));
      expect(cancelado.fechaHoraFin, dia.add(const Duration(hours: 11)));
    });
  });

  group('CancelTurnoUseCase — Esc.3.2 cancelación válida desde Confirmado', () {
    test('cambia el estado a Cancelado y persiste', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
        estado: TurnoEstado.confirmado,
      );

      final resultado = await useCase.call(t1.id);
      final cancelado = resultado.turnoCancelado;

      expect(cancelado.estado, TurnoEstado.cancelado);
      final persisted = await turnosRepository.getById(t1.id);
      expect(persisted!.estado, TurnoEstado.cancelado);
    });
  });

  group('CancelTurnoUseCase — turno inexistente', () {
    test('lanza TurnoNotFoundException', () async {
      expect(
        () => useCase.call('T-NO-EXISTE'),
        throwsA(isA<TurnoNotFoundException>()),
      );
    });
  });

  group('CancelTurnoUseCase — Esc.3.3 rechazo por estado terminal', () {
    test('lanza InvalidTurnoTransitionException si el turno está Cancelado y conserva su estado', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
        estado: TurnoEstado.cancelado,
      );

      expect(
        () => useCase.call(t1.id),
        throwsA(isA<InvalidTurnoTransitionException>()),
      );

      final persisted = await turnosRepository.getById(t1.id);
      expect(persisted!.estado, TurnoEstado.cancelado);
    });

    test('lanza InvalidTurnoTransitionException si el turno está Atendido y conserva su estado', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
        estado: TurnoEstado.atendido,
      );

      expect(
        () => useCase.call(t1.id),
        throwsA(isA<InvalidTurnoTransitionException>()),
      );

      final persisted = await turnosRepository.getById(t1.id);
      expect(persisted!.estado, TurnoEstado.atendido);
    });

    test('lanza InvalidTurnoTransitionException si el turno está Ausente y conserva su estado', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
        estado: TurnoEstado.ausente,
      );

      expect(
        () => useCase.call(t1.id),
        throwsA(isA<InvalidTurnoTransitionException>()),
      );

      final persisted = await turnosRepository.getById(t1.id);
      expect(persisted!.estado, TurnoEstado.ausente);
    });
  });

  group('CancelTurnoUseCase — REQ-006 propuesta de promoción (Esc.6.1/6.2)', () {
    test('consulta candidatos del veterinario liberado y arma la propuesta', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
      );
      final candidato = ListaEsperaEntry.create(
        mascotaId: 'm2',
        veterinarioId: 'V1',
        motivo: 'Vacuna anual',
      );
      listaEsperaRepository = _FakeListaEsperaRepository([candidato]);
      useCase = CancelTurnoUseCase(turnosRepository, listaEsperaRepository);

      final resultado = await useCase.call(t1.id);

      expect(listaEsperaRepository.ultimoVeterinarioIdConsultado, 'V1');
      expect(resultado.promocionPropuesta, isNotNull);
      expect(resultado.promocionPropuesta!.turnoLiberado.id, t1.id);
      expect(resultado.promocionPropuesta!.turnoLiberado.estado, TurnoEstado.cancelado);
      expect(resultado.promocionPropuesta!.candidatos, [candidato]);
    });

    test('sin candidatos disponibles no genera propuesta', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
      );

      final resultado = await useCase.call(t1.id);

      expect(resultado.promocionPropuesta, isNull);
    });

    test('solo propone candidatos del mismo veterinario o sin preferencia', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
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
      useCase = CancelTurnoUseCase(turnosRepository, listaEsperaRepository);

      final resultado = await useCase.call(t1.id);

      expect(resultado.promocionPropuesta, isNotNull);
      expect(resultado.promocionPropuesta!.candidatos, [sinPreferencia]);
    });
  });
}
