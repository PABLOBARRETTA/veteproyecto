import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';

/// Caso de uso para confirmar un [Turno] pendiente (04-design.md, REQ-003).
///
/// Cambia el estado a `confirmado` y actualiza `fechaUltimaModificacion`.
/// Mismo patrón que `CancelTurnoUseCase`/`MarkTurnoAusenteUseCase`, sin lista
/// de espera: confirmar no libera un hueco.
class ConfirmTurnoUseCase {
  final ITurnosRepository _turnosRepository;

  const ConfirmTurnoUseCase(this._turnosRepository);

  /// Lanza [TurnoNotFoundException] si [turnoId] no existe.
  /// Lanza [InvalidTurnoTransitionException] si el turno no puede pasar a
  /// `confirmado` (solo `pendiente -> confirmado` es válido, REQ-004).
  Future<Turno> call(String turnoId) async {
    final turno = await _turnosRepository.getById(turnoId);
    if (turno == null) {
      throw TurnoNotFoundException(turnoId);
    }
    if (!turno.estado.canTransitionTo(TurnoEstado.confirmado)) {
      throw InvalidTurnoTransitionException(
        turno.estado,
        TurnoEstado.confirmado,
      );
    }

    final confirmado = turno.copyWith(
      estado: TurnoEstado.confirmado,
      fechaUltimaModificacion: DateTime.now(),
    );
    await _turnosRepository.update(confirmado);
    return confirmado;
  }
}
