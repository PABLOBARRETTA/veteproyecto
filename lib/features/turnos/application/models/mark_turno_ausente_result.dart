import 'package:veteproyecto/features/turnos/application/models/promocion_propuesta.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';

/// Resultado de `MarkTurnoAusenteUseCase` (03-spec.md REQ-006 Esc.6.2).
///
/// Expone el turno recién marcado como `ausente` y, si hay candidatos en lista
/// de espera para el veterinario liberado, la [PromocionPropuesta] que la UI
/// debe presentar al operador. La propuesta NO se confirma automáticamente:
/// solo describe el hueco liberado y los candidatos en orden FIFO
/// (REQ-006/REQ-007, ADR-2).
class MarkTurnoAusenteResult {
  /// El turno que quedó en estado `ausente` (define el hueco liberado).
  final Turno turnoAusente;

  /// Candidatos a promover, o `null` si no hay ninguno disponible.
  final PromocionPropuesta? promocionPropuesta;

  const MarkTurnoAusenteResult({
    required this.turnoAusente,
    this.promocionPropuesta,
  });
}
