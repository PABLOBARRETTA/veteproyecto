import 'package:uuid/uuid.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';

/// Entidad de dominio para consultas veterinarias
class Consulta {
  final String id;
  final String mascotaId;
  final DateTime fechaConsulta;
  final String motivo;
  final String? sintomas;
  final String? diagnostico;
  final String? tratamiento;
  final String? observaciones;
  final String veterinario;
  final String? veterinarioId;
  final String? veterinarioMatricula;
  final String? turnoId;
  final DateTime? proximaCita;
  final List<String> adjuntos;
  final ConsultaEstado estado;
  final bool activa;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;
  final TipoEvento tipoEvento;

  /// Campos opcionales según tipo de evento
  final String? nombreVacuna;
  final String? loteVacuna;
  final DateTime? fechaVencimientoVacuna;
  final String? protocoloAnestesia;
  final String? productoDesparasitante;
  final DateTime? fechaVencimientoDesparasitacion;

  Consulta({
    required this.id,
    required this.mascotaId,
    required this.fechaConsulta,
    required this.motivo,
    this.sintomas,
    this.diagnostico,
    this.tratamiento,
    this.observaciones,
    required this.veterinario,
    this.veterinarioId,
    this.veterinarioMatricula,
    this.turnoId,
    this.proximaCita,
    required this.adjuntos,
    required this.estado,
    required this.activa,
    required this.fechaAlta,
    this.fechaBaja,
    this.tipoEvento = TipoEvento.consultaGeneral,
    this.nombreVacuna,
    this.loteVacuna,
    this.fechaVencimientoVacuna,
    this.protocoloAnestesia,
    this.productoDesparasitante,
    this.fechaVencimientoDesparasitacion,
  }) {
    // Validación de motivo
    final motivoTrimmed = motivo.trim();
    if (motivoTrimmed.length < 3) {
      throw ArgumentError('Motivo debe tener al menos 3 caracteres');
    }

    // Validación de veterinario
    final veterinarioTrimmed = veterinario.trim();
    if (veterinarioTrimmed.length < 2) {
      throw ArgumentError('Veterinario debe tener al menos 2 caracteres');
    }

    // Validación de fecha consulta no futura
    final now = DateTime.now();
    final fechaSinHora = DateTime(fechaConsulta.year, fechaConsulta.month, fechaConsulta.day);
    final hoySinHora = DateTime(now.year, now.month, now.day);
    
    if (fechaSinHora.isAfter(hoySinHora)) {
      throw ArgumentError('La fecha de consulta no puede ser futura');
    }
  }

  /// Factory constructor con generación de UUID v4 y valores por defecto
  factory Consulta.create({
    required String mascotaId,
    required DateTime fechaConsulta,
    required String motivo,
    required String veterinario,
    String? veterinarioId,
    String? veterinarioMatricula,
    String? turnoId,
    String? sintomas,
    String? diagnostico,
    String? tratamiento,
    String? observaciones,
    DateTime? proximaCita,
    List<String>? adjuntos,
    ConsultaEstado? estado,
    TipoEvento? tipoEvento,
    String? nombreVacuna,
    String? loteVacuna,
    DateTime? fechaVencimientoVacuna,
    String? protocoloAnestesia,
    String? productoDesparasitante,
    DateTime? fechaVencimientoDesparasitacion,
  }) {
    const uuid = Uuid();
    return Consulta(
      id: uuid.v4(),
      mascotaId: mascotaId,
      fechaConsulta: fechaConsulta,
      motivo: motivo,
      sintomas: sintomas,
      diagnostico: diagnostico,
      tratamiento: tratamiento,
      observaciones: observaciones,
      veterinario: veterinario,
      veterinarioId: veterinarioId,
      veterinarioMatricula: veterinarioMatricula,
      turnoId: turnoId,
      proximaCita: proximaCita,
      adjuntos: adjuntos ?? [],
      estado: estado ?? ConsultaEstado.pendiente,
      activa: true,
      fechaAlta: DateTime.now(),
      tipoEvento: tipoEvento ?? TipoEvento.consultaGeneral,
      nombreVacuna: nombreVacuna,
      loteVacuna: loteVacuna,
      fechaVencimientoVacuna: fechaVencimientoVacuna,
      protocoloAnestesia: protocoloAnestesia,
      productoDesparasitante: productoDesparasitante,
      fechaVencimientoDesparasitacion: fechaVencimientoDesparasitacion,
    );
  }

  /// Creates a copy of this Consulta with the given fields replaced
  Consulta copyWith({
    String? id,
    String? mascotaId,
    DateTime? fechaConsulta,
    String? motivo,
    String? sintomas,
    String? diagnostico,
    String? tratamiento,
    String? observaciones,
    String? veterinario,
    String? veterinarioId,
    String? veterinarioMatricula,
    String? turnoId,
    DateTime? proximaCita,
    List<String>? adjuntos,
    ConsultaEstado? estado,
    bool? activa,
    DateTime? fechaAlta,
    DateTime? fechaBaja,
    TipoEvento? tipoEvento,
    String? nombreVacuna,
    String? loteVacuna,
    DateTime? fechaVencimientoVacuna,
    String? protocoloAnestesia,
    String? productoDesparasitante,
    DateTime? fechaVencimientoDesparasitacion,
    bool clearFechaVencimientoDesparasitacion = false,
  }) {
    return Consulta(
      id: id ?? this.id,
      mascotaId: mascotaId ?? this.mascotaId,
      fechaConsulta: fechaConsulta ?? this.fechaConsulta,
      motivo: motivo ?? this.motivo,
      sintomas: sintomas ?? this.sintomas,
      diagnostico: diagnostico ?? this.diagnostico,
      tratamiento: tratamiento ?? this.tratamiento,
      observaciones: observaciones ?? this.observaciones,
      veterinario: veterinario ?? this.veterinario,
      veterinarioId: veterinarioId ?? this.veterinarioId,
      veterinarioMatricula: veterinarioMatricula ?? this.veterinarioMatricula,
      turnoId: turnoId ?? this.turnoId,
      proximaCita: proximaCita ?? this.proximaCita,
      adjuntos: adjuntos ?? this.adjuntos,
      estado: estado ?? this.estado,
      activa: activa ?? this.activa,
      fechaAlta: fechaAlta ?? this.fechaAlta,
      fechaBaja: fechaBaja ?? this.fechaBaja,
      tipoEvento: tipoEvento ?? this.tipoEvento,
      nombreVacuna: nombreVacuna ?? this.nombreVacuna,
      loteVacuna: loteVacuna ?? this.loteVacuna,
      fechaVencimientoVacuna: fechaVencimientoVacuna ?? this.fechaVencimientoVacuna,
      protocoloAnestesia: protocoloAnestesia ?? this.protocoloAnestesia,
      productoDesparasitante: productoDesparasitante ?? this.productoDesparasitante,
      fechaVencimientoDesparasitacion: clearFechaVencimientoDesparasitacion
          ? null
          : (fechaVencimientoDesparasitacion ??
              this.fechaVencimientoDesparasitacion),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Consulta && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
