import 'package:veteproyecto/features/turnos/application/models/promocion_propuesta.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart';

/// Calcula, de forma pura (sin I/O), qué huecos liberados (turnos
/// `cancelado`/`ausente`, hoy o a futuro) todavía tienen candidatos de lista
/// de espera esperando y cuyo horario no fue vuelto a ocupar por otro turno
/// activo del mismo veterinario (REQ-006/REQ-007).
///
/// Reemplaza el cálculo puntual que antes hacían `CancelTurnoUseCase` /
/// `MarkTurnoAusenteUseCase`: ahora se recalcula periódicamente (polling)
/// desde `promocionesDisponiblesProvider` para que el panel sea visible en
/// cualquier dispositivo, no solo en el que canceló el turno.
class CalcularPromocionesDisponiblesUseCase {
  final ValidateTurnoOverlapUseCase _validateOverlap;

  const CalcularPromocionesDisponiblesUseCase({
    ValidateTurnoOverlapUseCase validateOverlap =
        const ValidateTurnoOverlapUseCase(),
  }) : _validateOverlap = validateOverlap;

  List<PromocionPropuesta> call({
    required List<Turno> turnos,
    required List<ListaEsperaEntry> candidatos,
    required DateTime now,
  }) {
    if (candidatos.isEmpty) return const [];

    final activos =
        turnos.where((t) => t.estado != TurnoEstado.cancelado).toList();
    final propuestas = <PromocionPropuesta>[];

    for (final turno in turnos) {
      final esHuecoLiberado = turno.estado == TurnoEstado.cancelado ||
          turno.estado == TurnoEstado.ausente;
      if (!esHuecoLiberado) continue;
      if (turno.fechaHoraFin.isBefore(now)) continue;

      // El hueco ya fue vuelto a ocupar por otro turno activo del mismo
      // veterinario en el mismo horario: no hay nada que proponer.
      final activosDelVeterinario = activos
          .where((t) =>
              t.id != turno.id && t.veterinarioId == turno.veterinarioId)
          .toList();
      if (_validateOverlap(turno, activosDelVeterinario)) continue;

      final candidatosDelHueco = candidatos
          .where((c) =>
              c.veterinarioId == null || c.veterinarioId == turno.veterinarioId)
          .toList()
        ..sort((a, b) => a.fechaSolicitud.compareTo(b.fechaSolicitud));

      if (candidatosDelHueco.isEmpty) continue;

      propuestas.add(PromocionPropuesta(
        turnoLiberado: turno,
        candidatos: candidatosDelHueco,
        generadaEn: now,
      ));
    }

    return propuestas;
  }
}