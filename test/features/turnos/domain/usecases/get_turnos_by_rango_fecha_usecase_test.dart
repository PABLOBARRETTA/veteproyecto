import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/get_turnos_by_rango_fecha_usecase.dart';

/// Fake en memoria de [ITurnosRepository], mismo patrón que
/// `reschedule_turno_usecase_test.dart`/`cancel_turno_usecase_test.dart`.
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
  late GetTurnosByRangoFechaUseCase useCase;

  setUp(() {
    turnosRepository = _FakeTurnosRepository();
    useCase = GetTurnosByRangoFechaUseCase(turnosRepository);
  });

  final dia = DateTime(2026, 5, 1);

  Future<Turno> crearTurno({
    required String veterinarioId,
    required DateTime inicio,
    required DateTime fin,
    String mascotaId = 'm1',
  }) async {
    final turno = Turno.create(
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      fechaHoraInicio: inicio,
      fechaHoraFin: fin,
      motivo: 'Control',
    );
    await turnosRepository.create(turno);
    return turno;
  }

  group('GetTurnosByRangoFechaUseCase — REQ-008', () {
    test('Esc.8.1: turno totalmente contenido en el rango consultado → incluido', () async {
      await crearTurno(
        veterinarioId: 'V1',
        inicio: dia.add(const Duration(hours: 10)),
        fin: dia.add(const Duration(hours: 11)),
      );

      final resultado = await useCase(
        dia,
        dia.add(const Duration(hours: 23, minutes: 59)),
      );

      expect(resultado, hasLength(1));
      expect(resultado.first.veterinarioId, 'V1');
    });

    test('Esc.8.2: turno fuera del rango consultado → excluido', () async {
      await crearTurno(
        veterinarioId: 'V1',
        inicio: dia.add(const Duration(days: 5, hours: 10)),
        fin: dia.add(const Duration(days: 5, hours: 11)),
      );

      final resultado = await useCase(
        dia,
        dia.add(const Duration(hours: 23, minutes: 59)),
      );

      expect(resultado, isEmpty);
    });

    test(
      'Esc.8.3: turno con intersección parcial en el borde de medianoche → incluido',
      () async {
        await crearTurno(
          veterinarioId: 'V1',
          inicio: dia.add(const Duration(hours: 23, minutes: 30)),
          fin: dia.add(const Duration(days: 1, hours: 0, minutes: 30)),
        );

        final resultado = await useCase(
          dia,
          dia.add(const Duration(hours: 23, minutes: 59)),
        );

        expect(resultado, hasLength(1));
      },
    );

    test('Esc.8.4: ningún turno persistido → lista vacía, sin excepción', () async {
      final resultado = await useCase(
        dia,
        dia.add(const Duration(hours: 23, minutes: 59)),
      );

      expect(resultado, isEmpty);
    });
  });
}
