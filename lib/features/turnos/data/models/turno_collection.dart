import 'package:hive/hive.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';

part 'turno_collection.g.dart';

@HiveType(typeId: 5, adapterName: 'TurnoCollectionAdapter')
class TurnoCollection extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String mascotaId;

  @HiveField(2)
  final String veterinarioId;

  @HiveField(3)
  final DateTime fechaHoraInicio;

  @HiveField(4)
  final DateTime fechaHoraFin;

  @HiveField(5)
  final String estado;

  @HiveField(6)
  final String motivo;

  @HiveField(7)
  final String? observaciones;

  @HiveField(8)
  final DateTime fechaAlta;

  @HiveField(9)
  final DateTime? fechaUltimaModificacion;

  TurnoCollection({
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
  });

  /// Convert from domain entity to Hive collection
  factory TurnoCollection.fromEntity(Turno entity) {
    return TurnoCollection(
      id: entity.id,
      mascotaId: entity.mascotaId,
      veterinarioId: entity.veterinarioId,
      fechaHoraInicio: entity.fechaHoraInicio,
      fechaHoraFin: entity.fechaHoraFin,
      estado: entity.estado.toJson(),
      motivo: entity.motivo,
      observaciones: entity.observaciones,
      fechaAlta: entity.fechaAlta,
      fechaUltimaModificacion: entity.fechaUltimaModificacion,
    );
  }

  /// Convert from Hive collection to domain entity
  Turno toEntity() {
    return Turno(
      id: id,
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      fechaHoraInicio: fechaHoraInicio,
      fechaHoraFin: fechaHoraFin,
      estado: TurnoEstadoExtension.fromJson(estado),
      motivo: motivo,
      observaciones: observaciones,
      fechaAlta: fechaAlta,
      fechaUltimaModificacion: fechaUltimaModificacion,
    );
  }
}
