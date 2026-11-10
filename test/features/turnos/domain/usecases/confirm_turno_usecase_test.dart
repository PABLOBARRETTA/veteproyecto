import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/confirm_turno_usecase.dart';

/// Fake en memoria de [ITurnosRepository], mismo patrón que
/// `test/features/turnos/domain/usecases/cancel_turno_usecase_test.dart`.
class _FakeTurnosRepository implements ITurnosRepository {
  final Map<String, Turno> store = {};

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
  late ConfirmTurnoUseCase useCase;

  setUp(() {
    turnosRepository = _FakeTurnosRepository();
    useCase = ConfirmTurnoUseCase(turnosRepository);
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
    ).copyWith(fechaUltimaModificacion: DateTime(2020, 1, 1));
    await turnosRepository.create(turno);
    return turno;
  }

  group('ConfirmTurnoUseCase — REQ-003 (Pendiente → Confirmado)', () {
    test('cambia el estado a Confirmado y persiste el turno', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
      );

      final confirmado = await useCase.call(t1.id);

      expect(confirmado.estado, TurnoEstado.confirmado);
      final persisted = await turnosRepository.getById(t1.id);
      expect(persisted!.estado, TurnoEstado.confirmado);
    });

    test('actualiza fechaUltimaModificacion al momento de confirmar', () async {
      final t1 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 10),
        hasta: const Duration(hours: 11),
      );
      final anterior = t1.fechaUltimaModificacion!;

      final confirmado = await useCase.call(t1.id);

      expect(confirmado.fechaUltimaModificacion, isNotNull);
      expect(
        confirmado.fechaUltimaModificacion!.isAfter(anterior),
        isTrue,
      );
    });
  });

  group('ConfirmTurnoUseCase — turno inexistente', () {
    test('lanza TurnoNotFoundException', () async {
      expect(
        () => useCase.call('T-NO-EXISTE'),
        throwsA(isA<TurnoNotFoundException>()),
      );
    });
  });

  group('ConfirmTurnoUseCase — transiciones inválidas (REQ-003)', () {
    for (final estado in [
      TurnoEstado.confirmado,
      TurnoEstado.cancelado,
      TurnoEstado.atendido,
      TurnoEstado.ausente,
    ]) {
      test('lanza InvalidTurnoTransitionException desde ${estado.name} y conserva el estado',
          () async {
        final t = await crearTurno(
          veterinarioId: 'V1',
          desde: const Duration(hours: 10),
          hasta: const Duration(hours: 11),
          estado: estado,
        );

        expect(
          () => useCase.call(t.id),
          throwsA(isA<InvalidTurnoTransitionException>()),
        );

        final persisted = await turnosRepository.getById(t.id);
        expect(persisted!.estado, estado);
      });
    }
  });
}
