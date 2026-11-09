import 'package:uuid/uuid.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';

/// Entidad de dominio para turnos veterinarios.
class Turno {
  final String id;
  final String mascotaId;
  final String veterinarioId;
  final DateTime fechaHoraInicio;
  final DateTime fechaHoraFin;
  final TurnoEstado estado;
  final String motivo;
  final String? observaciones;
  final DateTime fechaAlta;
  final DateTime? fechaUltimaModificacion;

  Turno({
    required this.id,
    required this.mascotaId,
    required this.veterinarioId,
    required this.fechaHoraInicio,
    required this.fechaHoraFin,
    required this.estado,
    required this.motivo,
    this.observaciones,
    required this.fechaAlta,
    this.fechaUltimaModificacion,
  }) {
    if (motivo.trim().length < 3) {
      throw ArgumentError('Motivo debe tener al menos 3 caracteres');
    }
    if (!fechaHoraFin.isAfter(fechaHoraInicio)) {
      throw ArgumentError('fechaHoraFin debe ser posterior a fechaHoraInicio');
    }
    if (mascotaId.trim().isEmpty) {
      throw ArgumentError('mascotaId requerido');
    }
    if (veterinarioId.trim().isEmpty) {
      throw ArgumentError('veterinarioId requerido');
    }
  }

  /// Factory constructor con generación de UUID v4 y estado default Pendiente
  factory Turno.create({
    required String mascotaId,
    required String veterinarioId,
    required DateTime fechaHoraInicio,
    required DateTime fechaHoraFin,
    required String motivo,
    String? observaciones,
    TurnoEstado estado = TurnoEstado.pendiente,
  }) {
    const uuid = Uuid();
    return Turno(
      id: uuid.v4(),
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      fechaHoraInicio: fechaHoraInicio,
      fechaHoraFin: fechaHoraFin,
      estado: estado,
      motivo: motivo,
      observaciones: observaciones,
      fechaAlta: DateTime.now(),
    );
  }

  /// Creates a copy of this Turno with the given fields replaced
  Turno copyWith({
    String? id,
    String? mascotaId,
    String? veterinarioId,
    DateTime? fechaHoraInicio,
    DateTime? fechaHoraFin,
    TurnoEstado? estado,
    String? motivo,
    String? observaciones,
    DateTime? fechaAlta,
    DateTime? fechaUltimaModificacion,
  }) {
    return Turno(
      id: id ?? this.id,
      mascotaId: mascotaId ?? this.mascotaId,
      veterinarioId: veterinarioId ?? this.veterinarioId,
      fechaHoraInicio: fechaHoraInicio ?? this.fechaHoraInicio,
      fechaHoraFin: fechaHoraFin ?? this.fechaHoraFin,
      estado: estado ?? this.estado,
      motivo: motivo ?? this.motivo,
      observaciones: observaciones ?? this.observaciones,
      fechaAlta: fechaAlta ?? this.fechaAlta,
      fechaUltimaModificacion: fechaUltimaModificacion ?? this.fechaUltimaModificacion,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Turno && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
