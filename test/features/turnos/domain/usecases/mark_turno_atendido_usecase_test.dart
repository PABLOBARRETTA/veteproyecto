import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/mark_turno_atendido_usecase.dart';

/// Fake en memoria de [ITurnosRepository], mismo patrón que
/// `test/features/turnos/domain/usecases/mark_turno_ausente_usecase_test.dart`.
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
  late MarkTurnoAtendidoUseCase useCase;

  setUp(() {
    turnosRepository = _FakeTurnosRepository();
    useCase = MarkTurnoAtendidoUseCase(turnosRepository);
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
    ).copyWith(fechaUltimaModificacion: DateTime(2020, 1, 1));
    await turnosRepository.create(turno);
    return turno;
  }

  group('MarkTurnoAtendidoUseCase — REQ-004 (Confirmado → Atendido)', () {
    test('cambia el estado a Atendido y persiste el turno', () async {
      final t2 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 9),
        hasta: const Duration(hours: 10),
      );

      final atendido = await useCase.call(t2.id);

      expect(atendido.estado, TurnoEstado.atendido);
      final persisted = await turnosRepository.getById(t2.id);
      expect(persisted!.estado, TurnoEstado.atendido);
    });

    test('actualiza fechaUltimaModificacion al momento de atender', () async {
      final t2 = await crearTurno(
        veterinarioId: 'V1',
        desde: const Duration(hours: 9),
        hasta: const Duration(hours: 10),
      );
      final anterior = t2.fechaUltimaModificacion!;

      final atendido = await useCase.call(t2.id);

      expect(atendido.fechaUltimaModificacion, isNotNull);
      expect(atendido.fechaUltimaModificacion!.isAfter(anterior), isTrue);
    });
  });

  group('MarkTurnoAtendidoUseCase — turno inexistente', () {
    test('lanza TurnoNotFoundException', () async {
      expect(
        () => useCase.call('T-NO-EXISTE'),
        throwsA(isA<TurnoNotFoundException>()),
      );
    });
  });

  group('MarkTurnoAtendidoUseCase — transiciones inválidas (REQ-004)', () {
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
          hasta: const Duration(hours: 10),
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
