import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';

/// Caso de uso para marcar como atendido un [Turno] confirmado (04-design.md,
/// REQ-004).
///
/// Cambia el estado a `atendido` y actualiza `fechaUltimaModificacion`. La
/// derivación a consulta es una decisión manual de la UI: este caso de uso NO
/// crea ninguna `Consulta` (REQ-004 Esc.4.2).
class MarkTurnoAtendidoUseCase {
  final ITurnosRepository _turnosRepository;

  const MarkTurnoAtendidoUseCase(this._turnosRepository);

  /// Lanza [TurnoNotFoundException] si [turnoId] no existe.
  /// Lanza [InvalidTurnoTransitionException] si el turno no puede pasar a
  /// `atendido` (solo `confirmado -> atendido` es válido, REQ-004).
  Future<Turno> call(String turnoId) async {
    final turno = await _turnosRepository.getById(turnoId);
    if (turno == null) {
      throw TurnoNotFoundException(turnoId);
    }
    if (!turno.estado.canTransitionTo(TurnoEstado.atendido)) {
      throw InvalidTurnoTransitionException(
        turno.estado,
        TurnoEstado.atendido,
      );
    }

    final atendido = turno.copyWith(
      estado: TurnoEstado.atendido,
      fechaUltimaModificacion: DateTime.now(),
    );
    await _turnosRepository.update(atendido);
    return atendido;
  }
}
