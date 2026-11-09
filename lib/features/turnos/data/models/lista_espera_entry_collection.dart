import 'package:hive/hive.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_estado.dart';

part 'lista_espera_entry_collection.g.dart';

@HiveType(typeId: 6, adapterName: 'ListaEsperaEntryCollectionAdapter')
class ListaEsperaEntryCollection extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String mascotaId;

  @HiveField(2)
  final String? veterinarioId;

  @HiveField(3)
  final String motivo;

  @HiveField(4)
  final DateTime fechaSolicitud;

  @HiveField(5)
  final String estado;

  @HiveField(6)
  final String? observaciones;

  ListaEsperaEntryCollection({
    required this.id,
    required this.mascotaId,
    this.veterinarioId,
    required this.motivo,
    required this.fechaSolicitud,
    required this.estado,
    this.observaciones,
  });

  /// Convert from domain entity to Hive collection
  factory ListaEsperaEntryCollection.fromEntity(ListaEsperaEntry entity) {
    return ListaEsperaEntryCollection(
      id: entity.id,
      mascotaId: entity.mascotaId,
      veterinarioId: entity.veterinarioId,
      motivo: entity.motivo,
      fechaSolicitud: entity.fechaSolicitud,
      estado: entity.estado.toJson(),
      observaciones: entity.observaciones,
    );
  }

  /// Convert from Hive collection to domain entity
  ListaEsperaEntry toEntity() {
    return ListaEsperaEntry(
      id: id,
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      motivo: motivo,
      fechaSolicitud: fechaSolicitud,
      estado: ListaEsperaEstadoExtension.fromJson(estado),
      observaciones: observaciones,
    );
  }
}
