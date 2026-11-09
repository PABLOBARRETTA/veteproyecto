import 'package:hive/hive.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';

part 'consulta_collection.g.dart';

@HiveType(typeId: 3, adapterName: 'ConsultaCollectionAdapter')
class ConsultaCollection extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String mascotaId;

  @HiveField(2)
  final DateTime fechaConsulta;

  @HiveField(3)
  final String motivo;

  @HiveField(4)
  final String? sintomas;

  @HiveField(5)
  final String? diagnostico;

  @HiveField(6)
  final String? tratamiento;

  @HiveField(7)
  final String? observaciones;

  @HiveField(8)
  final String veterinario;

  @HiveField(9)
  final DateTime? proximaCita;

  @HiveField(10)
  final List<String> adjuntos;

  @HiveField(11)
  final String estado;

  @HiveField(12)
  final bool activa;

  @HiveField(13)
  final DateTime fechaAlta;

  @HiveField(14)
  final DateTime? fechaBaja;

  ConsultaCollection({
    required this.id,
    required this.mascotaId,
    required this.fechaConsulta,
    required this.motivo,
    this.sintomas,
    this.diagnostico,
    this.tratamiento,
    this.observaciones,
    required this.veterinario,
    this.proximaCita,
    required this.adjuntos,
    required this.estado,
    required this.activa,
    required this.fechaAlta,
    this.fechaBaja,
  });

  /// Serializa a Map para JSON
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'mascotaId': mascotaId,
      'fechaConsulta': fechaConsulta.toIso8601String(),
      'motivo': motivo,
      'sintomas': sintomas,
      'diagnostico': diagnostico,
      'tratamiento': tratamiento,
      'observaciones': observaciones,
      'veterinario': veterinario,
      'proximaCita': proximaCita?.toIso8601String(),
      'adjuntos': adjuntos,
      'estado': estado,
      'activa': activa,
      'fechaAlta': fechaAlta.toIso8601String(),
      'fechaBaja': fechaBaja?.toIso8601String(),
    };
  }

  /// Deserializa desde Map
  factory ConsultaCollection.fromMap(Map<String, dynamic> map) {
    return ConsultaCollection(
      id: map['id'] as String,
      mascotaId: map['mascotaId'] as String,
      fechaConsulta: DateTime.parse(map['fechaConsulta'] as String),
      motivo: map['motivo'] as String,
      sintomas: map['sintomas'] as String?,
      diagnostico: map['diagnostico'] as String?,
      tratamiento: map['tratamiento'] as String?,
      observaciones: map['observaciones'] as String?,
      veterinario: map['veterinario'] as String,
      proximaCita: map['proximaCita'] != null 
          ? DateTime.parse(map['proximaCita'] as String)
          : null,
      adjuntos: List<String>.from(map['adjuntos'] as List),
      estado: map['estado'] as String,
      activa: map['activa'] as bool,
      fechaAlta: DateTime.parse(map['fechaAlta'] as String),
      fechaBaja: map['fechaBaja'] != null
          ? DateTime.parse(map['fechaBaja'] as String)
          : null,
    );
  }

  /// Soft-lock logic: Opción C (APROBADA)
  /// 
  /// Campos bloqueados cuando estado=finalizada:
  /// - diagnostico, tratamiento, sintomas, fechaConsulta, veterinario, adjuntos
  /// 
  /// Campos editables cuando estado=finalizada:
  /// - observaciones, proximaCita, motivo
  bool isFieldEditableInEstado(String fieldName, ConsultaEstado estado) {
    // Si el estado NO es finalizada, todos los campos son editables
    if (estado != ConsultaEstado.finalizada) {
      return true;
    }

    // Estado ES finalizada: validar campo por campo
    const blockedFields = [
      'diagnostico',
      'tratamiento',
      'sintomas',
      'fechaConsulta',
      'veterinario',
      'adjuntos',
    ];

    // Si el campo está en la lista de bloqueados, NO es editable
    if (blockedFields.contains(fieldName)) {
      return false;
    }

    // Campos permitidos: observaciones, proximaCita, motivo
    return true;
  }
  
  /// Convert from domain entity to Hive collection
  factory ConsultaCollection.fromEntity(Consulta entity) {
    return ConsultaCollection(
      id: entity.id,
      mascotaId: entity.mascotaId,
      fechaConsulta: entity.fechaConsulta,
      motivo: entity.motivo,
      sintomas: entity.sintomas,
      diagnostico: entity.diagnostico,
      tratamiento: entity.tratamiento,
      observaciones: entity.observaciones,
      veterinario: entity.veterinario,
      proximaCita: entity.proximaCita,
      adjuntos: entity.adjuntos,
      estado: entity.estado.toJson(),
      activa: entity.activa,
      fechaAlta: entity.fechaAlta,
      fechaBaja: entity.fechaBaja,
    );
  }
  
  /// Convert from Hive collection to domain entity
  Consulta toEntity() {
    return Consulta(
      id: id,
      mascotaId: mascotaId,
      fechaConsulta: fechaConsulta,
      motivo: motivo,
      sintomas: sintomas,
      diagnostico: diagnostico,
      tratamiento: tratamiento,
      observaciones: observaciones,
      veterinario: veterinario,
      proximaCita: proximaCita,
      adjuntos: adjuntos,
      estado: ConsultaEstadoExtension.fromJson(estado),
      activa: activa,
      fechaAlta: fechaAlta,
      fechaBaja: fechaBaja,
    );
  }
}

