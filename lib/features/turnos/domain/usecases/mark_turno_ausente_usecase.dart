import 'package:veteproyecto/features/turnos/application/models/mark_turno_ausente_result.dart';
import 'package:veteproyecto/features/turnos/application/models/promocion_propuesta.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';

/// Caso de uso para marcar como ausente un [Turno] confirmado que no se
/// presentó (04-design.md §6.3, REQ-006 Esc.6.2).
///
/// Cambia el estado a `ausente` y devuelve un [MarkTurnoAusenteResult] con el
/// turno y, si corresponde, la [PromocionPropuesta] para el hueco liberado.
/// Consulta `IListaEsperaRepository` por los candidatos del veterinario del
/// turno, en orden FIFO; NO promueve a nadie: la confirmación es siempre
/// explícita del operador (REQ-007, ADR-2).
class MarkTurnoAusenteUseCase {
  final ITurnosRepository _turnosRepository;
  final IListaEsperaRepository _listaEsperaRepository;

  const MarkTurnoAusenteUseCase(
    this._turnosRepository,
    this._listaEsperaRepository,
  );

  /// Lanza [TurnoNotFoundException] si [turnoId] no existe.
  /// Lanza [InvalidTurnoTransitionException] si el turno no puede pasar a
  /// `ausente` (solo `confirmado -> ausente` es válido, REQ-004).
  Future<MarkTurnoAusenteResult> call(String turnoId) async {
    final turno = await _turnosRepository.getById(turnoId);
    if (turno == null) {
      throw TurnoNotFoundException(turnoId);
    }
    if (!turno.estado.canTransitionTo(TurnoEstado.ausente)) {
      throw InvalidTurnoTransitionException(turno.estado, TurnoEstado.ausente);
    }

    final ausente = turno.copyWith(
      estado: TurnoEstado.ausente,
      fechaUltimaModificacion: DateTime.now(),
    );
    await _turnosRepository.update(ausente);

    final candidatos = await _listaEsperaRepository.getCandidatos(
      veterinarioId: ausente.veterinarioId,
    );

    return MarkTurnoAusenteResult(
      turnoAusente: ausente,
      promocionPropuesta: candidatos.isEmpty
          ? null
          : PromocionPropuesta(
              turnoLiberado: ausente,
              candidatos: candidatos,
              generadaEn: DateTime.now(),
            ),
    );
  }
}
