import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart';

/// Caso de uso para la creación de un [Turno] (04-design.md, REQ-001).
///
/// Enmienda (ver 06-apply-progress.md §18.8): inyecta [IMascotasRepository]
/// como 4ª dependencia para validar la existencia de `mascotaId` antes de
/// comprobar solapamientos (REQ-001 Esc.1.5), cerrando el gap documentado
/// en §18.3.
class CreateTurnoUseCase {
  final ITurnosRepository _turnosRepository;
  final IVeterinariosRepository _veterinariosRepository;
  final IMascotasRepository _mascotasRepository;
  final ValidateTurnoOverlapUseCase _validateOverlap;

  const CreateTurnoUseCase(
    this._turnosRepository,
    this._veterinariosRepository,
    this._mascotasRepository,
    this._validateOverlap,
  );

  /// Crea un turno en estado `Pendiente` si el veterinario y la mascota
  /// existen y no hay solapamiento estricto (ADR-1) contra los turnos
  /// activos (no cancelados) del veterinario.
  ///
  /// Lanza [VeterinarioNotFoundException] si [veterinarioId] no existe.
  /// Lanza [MascotaNotFoundException] si [mascotaId] no existe.
  /// Lanza [TurnoOverlapException] si hay solapamiento real contra otro
  /// turno activo del mismo veterinario.
  Future<Turno> call({
    required String veterinarioId,
    required String mascotaId,
    required DateTime fechaHoraInicio,
    required DateTime fechaHoraFin,
    required String motivo,
    String? observaciones,
  }) async {
    final veterinario = await _veterinariosRepository.getById(veterinarioId);
    if (veterinario == null) {
      throw VeterinarioNotFoundException(veterinarioId);
    }

    final mascota = await _mascotasRepository.getById(mascotaId);
    if (mascota == null) {
      throw MascotaNotFoundException(mascotaId);
    }

    final propuesto = Turno.create(
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      fechaHoraInicio: fechaHoraInicio,
      fechaHoraFin: fechaHoraFin,
      motivo: motivo,
      observaciones: observaciones,
    );

    final existentesActivos = (await _turnosRepository.getTurnosByVeterinario(veterinarioId))
        .where((t) => t.estado != TurnoEstado.cancelado)
        .toList();

    if (_validateOverlap(propuesto, existentesActivos)) {
      throw TurnoOverlapException(
        'El turno propuesto solapa con un turno activo del veterinario "$veterinarioId"',
      );
    }

    await _turnosRepository.create(propuesto);
    return propuesto;
  }
}
