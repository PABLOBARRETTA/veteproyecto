import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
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

void main() {
  late _FakeTurnosRepository turnosRepository;
  late CancelTurnoUseCase useCase;

  setUp(() {
    turnosRepository = _FakeTurnosRepository();
    useCase = CancelTurnoUseCase(turnosRepository);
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

      final cancelado = await useCase.call(t1.id);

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

      final cancelado = await useCase.call(t1.id);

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

      final cancelado = await useCase.call(t1.id);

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
}