import 'package:hive/hive.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/extensions/consulta_status_x.dart';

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

  @HiveField(15)
  final String tipoEvento;

  @HiveField(16)
  final String? loteVacuna;

  @HiveField(17)
  final DateTime? fechaVencimientoVacuna;

  @HiveField(18)
  final String? protocoloAnestesia;

  @HiveField(19)
  final String? productoDesparasitante;

  @HiveField(20)
  final DateTime? fechaVencimientoDesparasitacion;

  @HiveField(21)
  final String? nombreVacuna;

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
    this.tipoEvento = 'consultaGeneral',
    this.loteVacuna,
    this.fechaVencimientoVacuna,
    this.protocoloAnestesia,
    this.productoDesparasitante,
    this.fechaVencimientoDesparasitacion,
    this.nombreVacuna,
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
      'tipoEvento': tipoEvento,
      'loteVacuna': loteVacuna,
      'fechaVencimientoVacuna': fechaVencimientoVacuna?.toIso8601String(),
      'protocoloAnestesia': protocoloAnestesia,
      'productoDesparasitante': productoDesparasitante,
      'fechaVencimientoDesparasitacion':
          fechaVencimientoDesparasitacion?.toIso8601String(),
      'nombreVacuna': nombreVacuna,
    };
  }

  /// Deserializa desde Map
  ///
  /// Retrocompatible: registros legacy sin `tipoEvento` (REQ-022) se cargan
  /// como `consultaGeneral` sin pérdida de datos.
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
      tipoEvento: map['tipoEvento'] as String? ?? 'consultaGeneral',
      loteVacuna: map['loteVacuna'] as String?,
      fechaVencimientoVacuna: map['fechaVencimientoVacuna'] != null
          ? DateTime.parse(map['fechaVencimientoVacuna'] as String)
          : null,
      protocoloAnestesia: map['protocoloAnestesia'] as String?,
      productoDesparasitante: map['productoDesparasitante'] as String?,
      fechaVencimientoDesparasitacion:
          map['fechaVencimientoDesparasitacion'] != null
              ? DateTime.parse(map['fechaVencimientoDesparasitacion'] as String)
              : null,
      nombreVacuna: map['nombreVacuna'] as String?,
    );
  }

  /// Soft-lock logic: Opción C (APROBADA)
  ///
  /// Delega en la matriz única del dominio `ConsultaStatusX` (REQ-026);
  /// UI y persistencia consumen la misma regla central.
  bool isFieldEditableInEstado(String fieldName, ConsultaEstado estado) {
    return estado.isFieldEditable(fieldName);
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
      tipoEvento: entity.tipoEvento.toJson(),
      nombreVacuna: entity.nombreVacuna,
      loteVacuna: entity.loteVacuna,
      fechaVencimientoVacuna: entity.fechaVencimientoVacuna,
      protocoloAnestesia: entity.protocoloAnestesia,
      productoDesparasitante: entity.productoDesparasitante,
      fechaVencimientoDesparasitacion: entity.fechaVencimientoDesparasitacion,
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
      tipoEvento: TipoEventoExtension.fromJson(tipoEvento),
      nombreVacuna: nombreVacuna,
      loteVacuna: loteVacuna,
      fechaVencimientoVacuna: fechaVencimientoVacuna,
      protocoloAnestesia: protocoloAnestesia,
      productoDesparasitante: productoDesparasitante,
      fechaVencimientoDesparasitacion: fechaVencimientoDesparasitacion,
    );
  }
}
