import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';

/// Caso de uso para cancelar un [Turno] existente (REQ-003).
///
/// Cambia el estado a `cancelado` y devuelve el turno actualizado. La
/// detección de candidatos promovibles para el hueco liberado ya NO ocurre
/// acá: se calcula de forma reactiva y periódica en
/// `promocionesDisponiblesProvider` (ver `CalcularPromocionesDisponiblesUseCase`),
/// para que sea visible desde cualquier dispositivo, no solo el que canceló.
class CancelTurnoUseCase {
  final ITurnosRepository _turnosRepository;

  const CancelTurnoUseCase(this._turnosRepository);

  /// Lanza [TurnoNotFoundException] si [turnoId] no existe.
  /// Lanza [InvalidTurnoTransitionException] si el turno está en un estado
  /// terminal (`cancelado`/`atendido`/`ausente`).
  Future<Turno> call(String turnoId) async {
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
    return cancelado;
  }
}