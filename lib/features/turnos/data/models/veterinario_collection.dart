import 'package:hive/hive.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';

part 'veterinario_collection.g.dart';

@HiveType(typeId: 4, adapterName: 'VeterinarioCollectionAdapter')
class VeterinarioCollection extends HiveObject {
  VeterinarioCollection({
    required this.id,
    required this.nombre,
    this.especialidad,
    required this.activo,
    required this.fechaAlta,
    this.fechaBaja,
  });

  /// Convert from domain entity to Hive collection
  factory VeterinarioCollection.fromEntity(Veterinario entity) {
    return VeterinarioCollection(
      id: entity.id,
      nombre: entity.nombre,
      especialidad: entity.especialidad,
      activo: entity.activo,
      fechaAlta: entity.fechaAlta,
      fechaBaja: entity.fechaBaja,
    );
  }

  @HiveField(3)
  final bool activo;

  @HiveField(2)
  final String? especialidad;

  @HiveField(4)
  final DateTime fechaAlta;

  @HiveField(5)
  final DateTime? fechaBaja;

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String nombre;

  /// Convert from Hive collection to domain entity
  Veterinario toEntity() {
    return Veterinario(
      id: id,
      nombre: nombre,
      especialidad: especialidad,
      activo: activo,
      fechaAlta: fechaAlta,
      fechaBaja: fechaBaja,
    );
  }
}
