
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';

/// Caso de uso para marcar como ausente un [Turno] confirmado que no se
/// presentó (REQ-006 Esc.6.2).
///
/// Cambia el estado a `ausente` y devuelve el turno actualizado. La
/// detección de candidatos promovibles ya NO ocurre acá (ver
/// `CalcularPromocionesDisponiblesUseCase` / `promocionesDisponiblesProvider`).
class MarkTurnoAusenteUseCase {
  final ITurnosRepository _turnosRepository;

  const MarkTurnoAusenteUseCase(this._turnosRepository);

  /// Lanza [TurnoNotFoundException] si [turnoId] no existe.
  /// Lanza [InvalidTurnoTransitionException] si el turno no puede pasar a
  /// `ausente` (solo `confirmado -> ausente` es válido, REQ-004).
  Future<Turno> call(String turnoId) async {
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
    return ausente;
  }
}