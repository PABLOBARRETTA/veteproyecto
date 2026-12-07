import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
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

void main() {
  late _FakeTurnosRepository turnosRepository;
  late MarkTurnoAusenteUseCase useCase;

  setUp(() {
    turnosRepository = _FakeTurnosRepository();
    useCase = MarkTurnoAusenteUseCase(turnosRepository);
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

      final ausente = await useCase.call(t2.id);

      expect(ausente.estado, TurnoEstado.ausente);
      final persisted = await turnosRepository.getById(t2.id);
      expect(persisted!.estado, TurnoEstado.ausente);
    });

    test('NO crea un Turno nuevo (ADR-2)', () async {
      final t2 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 9),
        hasta: const Duration(minutes: 30, hours: 9),
      );

      await useCase.call(t2.id);

      expect(turnosRepository.turnosCreados, 1);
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