import 'package:veteproyecto/features/turnos/application/models/cancel_turno_result.dart';
import 'package:veteproyecto/features/turnos/application/models/promocion_propuesta.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';

/// Caso de uso para cancelar un [Turno] existente (04-design.md §6.3, REQ-003).
///
/// Cambia el estado a `cancelado` y devuelve un [CancelTurnoResult] con el
/// turno cancelado y, si corresponde, la [PromocionPropuesta] para el hueco
/// liberado (REQ-006). Consulta `IListaEsperaRepository` por los candidatos del
/// veterinario del turno, en orden FIFO; NO promueve a nadie: la confirmación
/// es siempre explícita del operador (REQ-007).
class CancelTurnoUseCase {
  final ITurnosRepository _turnosRepository;
  final IListaEsperaRepository _listaEsperaRepository;

  const CancelTurnoUseCase(this._turnosRepository, this._listaEsperaRepository);

  /// Lanza [TurnoNotFoundException] si [turnoId] no existe.
  /// Lanza [InvalidTurnoTransitionException] si el turno está en un estado
  /// terminal (`cancelado`/`atendido`/`ausente`).
  Future<CancelTurnoResult> call(String turnoId) async {
    final turno = await _turnosRepository.getById(turnoId);
    if (turno == null) {
      throw TurnoNotFoundException(turnoId);
    }
    if (!turno.estado.canTransitionTo(TurnoEstado.cancelado)) {
      throw InvalidTurnoTransitionException(turno.estado, TurnoEstado.cancelado);
    }

    final cancelado = turno.copyWith(
      estado: TurnoEstado.cancelado,
      fechaUltimaModificacion: DateTime.now(),
    );
    await _turnosRepository.update(cancelado);

    final candidatos = await _listaEsperaRepository.getCandidatos(
      veterinarioId: cancelado.veterinarioId,
    );

    return CancelTurnoResult(
      turnoCancelado: cancelado,
      promocionPropuesta: candidatos.isEmpty
          ? null
          : PromocionPropuesta(
              turnoLiberado: cancelado,
              candidatos: candidatos,
              generadaEn: DateTime.now(),
            ),
    );
  }
}
