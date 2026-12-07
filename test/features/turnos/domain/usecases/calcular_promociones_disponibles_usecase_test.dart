import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/calcular_promociones_disponibles_usecase.dart';

void main() {
  final useCase = CalcularPromocionesDisponiblesUseCase();
  final ahora = DateTime(2026, 5, 1, 8);

  Turno crearTurno({
    required String id,
    required String veterinarioId,
    required Duration desde,
    required Duration hasta,
    TurnoEstado estado = TurnoEstado.cancelado,
  }) {
    return Turno(
      id: id,
      mascotaId: 'm1',
      veterinarioId: veterinarioId,
      fechaHoraInicio: ahora.add(desde),
      fechaHoraFin: ahora.add(hasta),
      estado: estado,
      motivo: 'Control',
      fechaAlta: ahora,
    );
  }

  test('arma una propuesta cuando hay candidatos del mismo veterinario', () {
    final t1 = crearTurno(
      id: 't1',
      veterinarioId: 'V1',
      desde: const Duration(hours: 2),
      hasta: const Duration(hours: 3),
    );
    final candidato = ListaEsperaEntry.create(
      mascotaId: 'm2',
      veterinarioId: 'V1',
      motivo: 'Vacuna anual',
    );

    final propuestas = useCase(turnos: [t1], candidatos: [candidato], now: ahora);

    expect(propuestas, hasLength(1));
    expect(propuestas.single.turnoLiberado.id, 't1');
    expect(propuestas.single.candidatos, [candidato]);
  });

  test('sin candidatos disponibles no genera propuestas', () {
    final t1 = crearTurno(
      id: 't1',
      veterinarioId: 'V1',
      desde: const Duration(hours: 2),
      hasta: const Duration(hours: 3),
    );

    final propuestas = useCase(turnos: [t1], candidatos: const [], now: ahora);

    expect(propuestas, isEmpty);
  });

  test('solo propone candidatos del mismo veterinario o sin preferencia', () {
    final t1 = crearTurno(
      id: 't1',
      veterinarioId: 'V1',
      desde: const Duration(hours: 2),
      hasta: const Duration(hours: 3),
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

    final propuestas = useCase(
      turnos: [t1],
      candidatos: [deOtroVeterinario, sinPreferencia],
      now: ahora,
    );

    expect(propuestas, hasLength(1));
    expect(propuestas.single.candidatos, [sinPreferencia]);
  });

  test('no propone un hueco ya vuelto a ocupar por otro turno activo del mismo veterinario', () {
    final liberado = crearTurno(
      id: 't1',
      veterinarioId: 'V1',
      desde: const Duration(hours: 2),
      hasta: const Duration(hours: 3),
    );
    final reocupado = crearTurno(
      id: 't2',
      veterinarioId: 'V1',
      desde: const Duration(hours: 2),
      hasta: const Duration(hours: 3),
      estado: TurnoEstado.pendiente,
    );
    final candidato = ListaEsperaEntry.create(
      mascotaId: 'm2',
      veterinarioId: 'V1',
      motivo: 'Vacuna anual',
    );

    final propuestas = useCase(
      turnos: [liberado, reocupado],
      candidatos: [candidato],
      now: ahora,
    );

    expect(propuestas, isEmpty);
  });

  test('no propone huecos ya pasados', () {
    final t1 = crearTurno(
      id: 't1',
      veterinarioId: 'V1',
      desde: const Duration(hours: -3),
      hasta: const Duration(hours: -2),
    );
    final candidato = ListaEsperaEntry.create(
      mascotaId: 'm2',
      veterinarioId: 'V1',
      motivo: 'Vacuna anual',
    );

    final propuestas = useCase(turnos: [t1], candidatos: [candidato], now: ahora);

    expect(propuestas, isEmpty);
  });

  test('incluye huecos liberados por ausencia, no solo por cancelación', () {
    final t1 = crearTurno(
      id: 't1',
      veterinarioId: 'V1',
      desde: const Duration(hours: 2),
      hasta: const Duration(hours: 3),
      estado: TurnoEstado.ausente,
    );
    final candidato = ListaEsperaEntry.create(
      mascotaId: 'm2',
      veterinarioId: 'V1',
      motivo: 'Vacuna anual',
    );

    final propuestas = useCase(turnos: [t1], candidatos: [candidato], now: ahora);

    expect(propuestas, hasLength(1));
  });
}