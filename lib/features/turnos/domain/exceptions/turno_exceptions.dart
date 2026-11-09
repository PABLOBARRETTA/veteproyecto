import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';

/// Lanzada cuando un turno propuesto solapa con uno existente del mismo veterinario.
class TurnoOverlapException implements Exception {
  final String message;
  TurnoOverlapException(this.message);

  @override
  String toString() => 'TurnoOverlapException: $message';
}

/// Lanzada cuando se referencia un turno por un id inexistente.
class TurnoNotFoundException implements Exception {
  final String turnoId;
  TurnoNotFoundException(this.turnoId);

  @override
  String toString() => 'TurnoNotFoundException: turno "$turnoId" no encontrado';
}

/// Lanzada cuando se referencia un veterinario por un id inexistente.
class VeterinarioNotFoundException implements Exception {
  final String veterinarioId;
  VeterinarioNotFoundException(this.veterinarioId);

  @override
  String toString() => 'VeterinarioNotFoundException: veterinario "$veterinarioId" no encontrado';
}

/// Lanzada cuando se referencia una mascota por un id inexistente (REQ-001 Esc.1.5).
class MascotaNotFoundException implements Exception {
  final String mascotaId;
  MascotaNotFoundException(this.mascotaId);

  @override
  String toString() => 'MascotaNotFoundException: mascota "$mascotaId" no encontrada';
}

/// Lanzada cuando se intenta operar sobre un veterinario marcado como inactivo.
class VeterinarioInactivoException implements Exception {
  final String veterinarioId;
  VeterinarioInactivoException(this.veterinarioId);

  @override
  String toString() => 'VeterinarioInactivoException: veterinario "$veterinarioId" está inactivo';
}

/// Lanzada cuando se solicita una transición de TurnoEstado no permitida.
class InvalidTurnoTransitionException implements Exception {
  final TurnoEstado desde;
  final TurnoEstado hasta;
  InvalidTurnoTransitionException(this.desde, this.hasta);

  @override
  String toString() => 'InvalidTurnoTransitionException: $desde -> $hasta no es una transición válida';
}

/// Lanzada cuando se referencia una entrada de lista de espera por un id inexistente.
class ListaEsperaEntryNotFoundException implements Exception {
  final String entryId;
  ListaEsperaEntryNotFoundException(this.entryId);

  @override
  String toString() => 'ListaEsperaEntryNotFoundException: entrada "$entryId" no encontrada';
}
