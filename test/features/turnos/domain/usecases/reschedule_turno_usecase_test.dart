import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/reschedule_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart';

/// Fake en memoria de [ITurnosRepository], mismo patrón que
/// `test/features/turnos/domain/usecases/create_turno_usecase_test.dart`.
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
  late RescheduleTurnoUseCase useCase;

  setUp(() {
    turnosRepository = _FakeTurnosRepository();
    // ValidateTurnoOverlapUseCase es puro/sin dependencias — se usa la
    // implementación real (mismo criterio que create_turno_usecase_test.dart).
    useCase = RescheduleTurnoUseCase(turnosRepository, ValidateTurnoOverlapUseCase());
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

  group('RescheduleTurnoUseCase — Esc.2.1 reprogramación exitosa', () {
    test('actualiza fechaHoraInicio/fechaHoraFin y queda recuperable en el nuevo rango', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
      );

      final actualizado = await useCase.call(
        turnoId: t1.id,
        nuevaFechaHoraInicio: dia.add(const Duration(hours: 14)),
        nuevaFechaHoraFin: dia.add(const Duration(hours: 15)),
      );

      expect(actualizado.fechaHoraInicio, dia.add(const Duration(hours: 14)));
      expect(actualizado.fechaHoraFin, dia.add(const Duration(hours: 15)));

      final enRangoViejo = await turnosRepository.getTurnosByRangoFecha(
        dia.add(const Duration(hours: 10)),
        dia.add(const Duration(hours: 11)),
      );
      expect(enRangoViejo.map((t) => t.id), isNot(contains(t1.id)));

      final enRangoNuevo = await turnosRepository.getTurnosByRangoFecha(
        dia.add(const Duration(hours: 14)),
        dia.add(const Duration(hours: 15)),
      );
      expect(enRangoNuevo.map((t) => t.id), contains(t1.id));
    });
  });

  group('RescheduleTurnoUseCase — Esc.2.2 rechazo por solapamiento contra otro turno', () {
    test('lanza TurnoOverlapException y conserva el horario original', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
      );
      await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 14),
        hasta: const Duration(hours: 15),
        mascotaId: 'm2',
      );

      expect(
        () => useCase.call(
          turnoId: t1.id,
          nuevaFechaHoraInicio: dia.add(const Duration(hours: 14, minutes: 30)),
          nuevaFechaHoraFin: dia.add(const Duration(hours: 15, minutes: 30)),
        ),
        throwsA(isA<TurnoOverlapException>()),
      );

      final persisted = await turnosRepository.getById(t1.id);
      expect(persisted!.fechaHoraInicio, dia.add(const Duration(hours: 10)));
      expect(persisted.fechaHoraFin, dia.add(const Duration(hours: 11)));
    });
  });

  group('RescheduleTurnoUseCase — Esc.2.3 auto-exclusión', () {
    test('reprogramar sin cambiar de franja no se auto-rechaza por solapamiento', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
      );

      final actualizado = await useCase.call(
        turnoId: t1.id,
        nuevaFechaHoraInicio: dia.add(const Duration(hours: 10)),
        nuevaFechaHoraFin: dia.add(const Duration(hours: 11)),
      );

      expect(actualizado.id, t1.id);
      expect(actualizado.fechaHoraInicio, dia.add(const Duration(hours: 10)));
    });

    test('un horario que se superpone únicamente consigo mismo no se auto-rechaza', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
      );

      final actualizado = await useCase.call(
        turnoId: t1.id,
        nuevaFechaHoraInicio: dia.add(const Duration(hours: 10, minutes: 15)),
        nuevaFechaHoraFin: dia.add(const Duration(hours: 11, minutes: 15)),
      );

      expect(actualizado.fechaHoraInicio, dia.add(const Duration(hours: 10, minutes: 15)));
    });
  });

  group('RescheduleTurnoUseCase — turno inexistente', () {
    test('lanza TurnoNotFoundException', () async {
      expect(
        () => useCase.call(
          turnoId: 'T-NO-EXISTE',
          nuevaFechaHoraInicio: dia.add(const Duration(hours: 10)),
          nuevaFechaHoraFin: dia.add(const Duration(hours: 11)),
        ),
        throwsA(isA<TurnoNotFoundException>()),
      );
    });
  });

  group('RescheduleTurnoUseCase — rechazo por estado terminal', () {
    test('lanza InvalidTurnoTransitionException si el turno está Cancelado', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
        estado: TurnoEstado.cancelado,
      );

      expect(
        () => useCase.call(
          turnoId: t1.id,
          nuevaFechaHoraInicio: dia.add(const Duration(hours: 14)),
          nuevaFechaHoraFin: dia.add(const Duration(hours: 15)),
        ),
        throwsA(isA<InvalidTurnoTransitionException>()),
      );
    });

    test('lanza InvalidTurnoTransitionException si el turno está Atendido', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
        estado: TurnoEstado.atendido,
      );

      expect(
        () => useCase.call(
          turnoId: t1.id,
          nuevaFechaHoraInicio: dia.add(const Duration(hours: 14)),
          nuevaFechaHoraFin: dia.add(const Duration(hours: 15)),
        ),
        throwsA(isA<InvalidTurnoTransitionException>()),
      );
    });

    test('lanza InvalidTurnoTransitionException si el turno está Ausente', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
        estado: TurnoEstado.ausente,
      );

      expect(
        () => useCase.call(
          turnoId: t1.id,
          nuevaFechaHoraInicio: dia.add(const Duration(hours: 14)),
          nuevaFechaHoraFin: dia.add(const Duration(hours: 15)),
        ),
        throwsA(isA<InvalidTurnoTransitionException>()),
      );
    });
  });

  group('RescheduleTurnoUseCase — filtrado de existentes', () {
    test('un turno Cancelado del mismo veterinario no bloquea la reprogramación', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
      );
      await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 14),
        hasta: const Duration(hours: 15),
        estado: TurnoEstado.cancelado,
        mascotaId: 'm2',
      );

      final actualizado = await useCase.call(
        turnoId: t1.id,
        nuevaFechaHoraInicio: dia.add(const Duration(hours: 14)),
        nuevaFechaHoraFin: dia.add(const Duration(hours: 15)),
      );

      expect(actualizado.fechaHoraInicio, dia.add(const Duration(hours: 14)));
    });
  });
}
