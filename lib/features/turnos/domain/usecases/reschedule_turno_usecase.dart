import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart';

/// Caso de uso para reprogramar un [Turno] existente (04-design.md §6.2, REQ-002).
class RescheduleTurnoUseCase {
  final ITurnosRepository _turnosRepository;
  final ValidateTurnoOverlapUseCase _validateOverlap;

  const RescheduleTurnoUseCase(this._turnosRepository, this._validateOverlap);

  /// Cambia `fechaHoraInicio`/`fechaHoraFin` de [turnoId], validando
  /// solapamiento contra los DEMÁS turnos activos del mismo veterinario
  /// (el propio turno se excluye de la comparación — REQ-002 Esc.2.3).
  ///
  /// Lanza [TurnoNotFoundException] si [turnoId] no existe.
  /// Lanza [InvalidTurnoTransitionException] si el turno está en un estado
  /// terminal (`cancelado`/`atendido`/`ausente`).
  /// Lanza [TurnoOverlapException] si hay solapamiento real contra otro
  /// turno activo del mismo veterinario.
  Future<Turno> call({
    required String turnoId,
    required DateTime nuevaFechaHoraInicio,
    required DateTime nuevaFechaHoraFin,
  }) async {
    final turno = await _turnosRepository.getById(turnoId);
    if (turno == null) {
      throw TurnoNotFoundException(turnoId);
    }
    if (turno.estado == TurnoEstado.cancelado ||
        turno.estado == TurnoEstado.atendido ||
        turno.estado == TurnoEstado.ausente) {
      throw InvalidTurnoTransitionException(turno.estado, turno.estado);
    }

    final propuesto = turno.copyWith(
      fechaHoraInicio: nuevaFechaHoraInicio,
      fechaHoraFin: nuevaFechaHoraFin,
    );

    final existentes = (await _turnosRepository.getTurnosByVeterinario(turno.veterinarioId))
        .where((t) => t.id != turno.id && t.estado != TurnoEstado.cancelado)
        .toList();

    if (_validateOverlap(propuesto, existentes)) {
      throw TurnoOverlapException(
        'La reprogramación se solapa con otro turno activo del veterinario "${turno.veterinarioId}"',
      );
    }

    final actualizado = propuesto.copyWith(fechaUltimaModificacion: DateTime.now());
    await _turnosRepository.update(actualizado);
    return actualizado;
  }
}
