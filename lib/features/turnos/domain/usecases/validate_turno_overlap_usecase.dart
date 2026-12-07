import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';

/// Validador puro de solapamiento de turnos para un mismo veterinario.
///
/// Sin dependencias de Hive/Flutter — 100% testeable en aislamiento.
class ValidateTurnoOverlapUseCase {
  const ValidateTurnoOverlapUseCase();

  /// Devuelve `true` si [propuesto] solapa con algún turno activo de [existentes].
  ///
  /// - Solapamiento estricto de intervalos `[inicio, fin)`: turnos contiguos
  ///   (`fin_A == inicio_B`) NO se consideran solapados.
  /// - [existentes] debe venir pre-filtrado por el caller (mismo veterinarioId,
  ///   estado != cancelado, excluyendo el propio turno si es un reschedule).
  /// - [bufferMinutes] (default 0) extiende simétricamente cada turno de
  ///   [existentes] antes de comparar: `[inicio - buffer, fin + buffer)`.
  bool call(
    Turno propuesto,
    List<Turno> existentes, {
    int bufferMinutes = 0,
  }) {
    final buffer = Duration(minutes: bufferMinutes);
    for (final existente in existentes) {
      final inicioExt = existente.fechaHoraInicio.subtract(buffer);
      final finExt = existente.fechaHoraFin.add(buffer);
      final solapa = propuesto.fechaHoraInicio.isBefore(finExt) &&
          inicioExt.isBefore(propuesto.fechaHoraFin);
      if (solapa) return true;
    }
    return false;
  }
}
