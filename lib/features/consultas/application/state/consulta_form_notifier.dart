import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/extensions/consulta_status_x.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';

class ConsultaFormState {
  final String? id;
  final String mascotaId;
  final String motivo;
  final String? sintomas;
  final String? diagnostico;
  final String? tratamiento;
  final String? observaciones;
  final String veterinario;
  final DateTime fechaConsulta;
  final DateTime? proximaCita;
  final List<AttachmentFile> adjuntos;
  final ConsultaEstado estado;
  final TipoEvento tipoEvento;

  /// Campos opcionales según tipo de evento
  final String? nombreVacuna;
  final String? loteVacuna;
  final DateTime? fechaVencimientoVacuna;
  final String? protocoloAnestesia;
  final String? productoDesparasitante;
  final DateTime? fechaVencimientoDesparasitacion;
  final Map<String, String> errors;
  final bool isLoading;

  const ConsultaFormState({
    this.id,
    required this.mascotaId,
    this.motivo = '',
    this.sintomas,
    this.diagnostico,
    this.tratamiento,
    this.observaciones,
    this.veterinario = '',
    required this.fechaConsulta,
    this.proximaCita,
    this.adjuntos = const [],
    this.estado = ConsultaEstado.pendiente,
    this.tipoEvento = TipoEvento.consultaGeneral,
    this.nombreVacuna,
    this.loteVacuna,
    this.fechaVencimientoVacuna,
    this.protocoloAnestesia,
    this.productoDesparasitante,
    this.fechaVencimientoDesparasitacion,
    this.errors = const {},
    this.isLoading = false,
  });

  ConsultaFormState copyWith({
    String? id,
    String? mascotaId,
    String? motivo,
    String? sintomas,
    String? diagnostico,
    String? tratamiento,
    String? observaciones,
    String? veterinario,
    DateTime? fechaConsulta,
    DateTime? proximaCita,
    List<AttachmentFile>? adjuntos,
    ConsultaEstado? estado,
    TipoEvento? tipoEvento,
    String? nombreVacuna,
    String? loteVacuna,
    DateTime? fechaVencimientoVacuna,
    String? protocoloAnestesia,
    String? productoDesparasitante,
    DateTime? fechaVencimientoDesparasitacion,
    Map<String, String>? errors,
    bool? isLoading,
    bool clearNombreVacuna = false,
    bool clearLoteVacuna = false,
    bool clearFechaVencimientoVacuna = false,
    bool clearProtocoloAnestesia = false,
    bool clearProductoDesparasitante = false,
    bool clearFechaVencimientoDesparasitacion = false,
  }) {
    return ConsultaFormState(
      id: id ?? this.id,
      mascotaId: mascotaId ?? this.mascotaId,
      motivo: motivo ?? this.motivo,
      sintomas: sintomas ?? this.sintomas,
      diagnostico: diagnostico ?? this.diagnostico,
      tratamiento: tratamiento ?? this.tratamiento,
      observaciones: observaciones ?? this.observaciones,
      veterinario: veterinario ?? this.veterinario,
      fechaConsulta: fechaConsulta ?? this.fechaConsulta,
      proximaCita: proximaCita ?? this.proximaCita,
      adjuntos: adjuntos ?? this.adjuntos,
      estado: estado ?? this.estado,
      tipoEvento: tipoEvento ?? this.tipoEvento,
      nombreVacuna:
          clearNombreVacuna ? null : (nombreVacuna ?? this.nombreVacuna),
      loteVacuna: clearLoteVacuna ? null : (loteVacuna ?? this.loteVacuna),
      fechaVencimientoVacuna: clearFechaVencimientoVacuna
          ? null
          : (fechaVencimientoVacuna ?? this.fechaVencimientoVacuna),
      protocoloAnestesia: clearProtocoloAnestesia
          ? null
          : (protocoloAnestesia ?? this.protocoloAnestesia),
      productoDesparasitante: clearProductoDesparasitante
          ? null
          : (productoDesparasitante ?? this.productoDesparasitante),
      fechaVencimientoDesparasitacion: clearFechaVencimientoDesparasitacion
          ? null
          : (fechaVencimientoDesparasitacion ??
              this.fechaVencimientoDesparasitacion),
      errors: errors ?? this.errors,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class ConsultaFormNotifier extends StateNotifier<ConsultaFormState> {
  ConsultaFormNotifier({required String mascotaId})
      : super(ConsultaFormState(
          mascotaId: mascotaId,
          fechaConsulta: DateTime.now(),
        ));

  void addAdjunto(AttachmentFile adjunto) {
    state = state.copyWith(adjuntos: [...state.adjuntos, adjunto]);
  }

  void removeAdjunto(int index) {
    final list = [...state.adjuntos];
    list.removeAt(index);
    state = state.copyWith(adjuntos: list);
  }

  void updateMotivo(String motivo) {
    state = state.copyWith(motivo: motivo);
  }

  void updateVeterinario(String veterinario) {
    state = state.copyWith(veterinario: veterinario);
  }

  void updateSintomas(String? sintomas) {
    state = state.copyWith(sintomas: sintomas);
  }

  void updateDiagnostico(String? diagnostico) {
    state = state.copyWith(diagnostico: diagnostico);
  }

  void updateTratamiento(String? tratamiento) {
    state = state.copyWith(tratamiento: tratamiento);
  }

  void updateObservaciones(String? observaciones) {
    state = state.copyWith(observaciones: observaciones);
  }

  void updateEstado(ConsultaEstado estado) {
    state = state.copyWith(estado: estado);
  }

  /// Cambia el tipo de evento y limpia los campos condicionales del tipo
  /// anterior para evitar que datos de otro tipo se persistan (REQ-021).
  ///
  /// Bloqueado cuando la consulta está finalizada (REQ-026).
  void updateTipoEvento(TipoEvento tipoEvento) {
    if (!state.estado.isFieldEditable('tipoEvento')) return;
    state = state.copyWith(
      tipoEvento: tipoEvento,
      clearNombreVacuna: true,
      clearLoteVacuna: true,
      clearFechaVencimientoVacuna: true,
      clearProtocoloAnestesia: true,
      clearProductoDesparasitante: true,
      clearFechaVencimientoDesparasitacion: true,
    );
  }

  void updateNombreVacuna(String? nombreVacuna) {
    state = nombreVacuna == null
        ? state.copyWith(clearNombreVacuna: true)
        : state.copyWith(nombreVacuna: nombreVacuna);
  }

  void updateLoteVacuna(String? loteVacuna) {
    state = state.copyWith(loteVacuna: loteVacuna);
  }

  void updateFechaVencimientoVacuna(DateTime? fecha) {
    state = state.copyWith(fechaVencimientoVacuna: fecha);
  }

  void updateProtocoloAnestesia(String? protocoloAnestesia) {
    state = state.copyWith(protocoloAnestesia: protocoloAnestesia);
  }

  void updateProductoDesparasitante(String? productoDesparasitante) {
    state = state.copyWith(productoDesparasitante: productoDesparasitante);
  }

  /// Setea o limpia el refuerzo de desparasitación.
  ///
  /// Bloqueado cuando la consulta está finalizada (REQ-026).
  void updateFechaVencimientoDesparasitacion(DateTime? fecha) {
    if (!state.estado.isFieldEditable('fechaVencimientoDesparasitacion')) {
      return;
    }
    state = fecha == null
        ? state.copyWith(clearFechaVencimientoDesparasitacion: true)
        : state.copyWith(fechaVencimientoDesparasitacion: fecha);
  }

  void updateFechaConsulta(DateTime fecha) {
    state = state.copyWith(fechaConsulta: fecha);
  }

  void updateProximaCita(DateTime? fecha) {
    state = state.copyWith(proximaCita: fecha);
  }

  void updateAdjuntos(List<AttachmentFile> adjuntos) {
    state = state.copyWith(adjuntos: adjuntos);
  }
}
