import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart';

/// Caso de uso para promover una [ListaEsperaEntry] a un [Turno] real
/// (04-design.md §6.4, REQ-007). Única vía de confirmación: una invocación
/// explícita del operador (un solo clic), nunca un listener/stream automático.
class PromoteListaEsperaEntryUseCase {
  final IListaEsperaRepository _listaEsperaRepository;
  final ITurnosRepository _turnosRepository;
  final ValidateTurnoOverlapUseCase _validateOverlap;

  const PromoteListaEsperaEntryUseCase(
    this._listaEsperaRepository,
    this._turnosRepository,
    this._validateOverlap,
  );

  /// Crea un [Turno] Pendiente para la entry en el hueco horario confirmado
  /// por el operador y marca la entry como promovida.
  ///
  /// Lanza [ListaEsperaEntryNotFoundException] si [listaEsperaEntryId] no existe.
  /// Lanza [TurnoOverlapException] si el hueco ya fue ocupado por otro turno
  /// activo del mismo veterinario (re-chequeo defensivo).
  Future<Turno> call({
    required String listaEsperaEntryId,
    required String veterinarioId,
    required DateTime fechaHoraInicio,
    required DateTime fechaHoraFin,
    int bufferMinutes = 0,
  }) async {
    final entry = await _listaEsperaRepository.getById(listaEsperaEntryId);
    if (entry == null) {
      throw ListaEsperaEntryNotFoundException(listaEsperaEntryId);
    }

    final propuesto = Turno.create(
      mascotaId: entry.mascotaId,
      veterinarioId: veterinarioId,
      fechaHoraInicio: fechaHoraInicio,
      fechaHoraFin: fechaHoraFin,
      motivo: entry.motivo,
    );

    final existentes = (await _turnosRepository.getTurnosByVeterinario(veterinarioId))
        .where((t) => t.estado != TurnoEstado.cancelado)
        .toList();

    if (_validateOverlap(propuesto, existentes, bufferMinutes: bufferMinutes)) {
      throw TurnoOverlapException('El slot liberado ya no está disponible');
    }

    await _turnosRepository.create(propuesto);
    await _listaEsperaRepository.marcarPromovida(entry.id);
    return propuesto;
  }
}
