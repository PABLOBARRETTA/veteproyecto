import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';

/// Matriz ÚNICA de editabilidad (soft-lock) del dominio.
///
/// Fuente única de verdad consumida tanto por la UI del formulario como por
/// la capa de persistencia (REQ-026). Antes la matriz estaba duplicada en
/// `ConsultaFormPage` y `ConsultaCollection`.
///
/// Campos bloqueados cuando estado=finalizada:
/// - diagnostico, tratamiento, sintomas, fechaConsulta, veterinario, adjuntos
/// - tipoEvento y sus campos clínicos condicionales (loteVacuna,
///   fechaVencimientoVacuna, protocoloAnestesia, productoDesparasitante)
///
/// Campos editables cuando estado=finalizada:
/// - observaciones, proximaCita, motivo
extension ConsultaStatusX on ConsultaEstado {
  /// Campos bloqueados cuando estado=finalizada (REQ-026 + REQ-021 Esc. 3)
  static const Set<String> blockedFieldsWhenFinalizada = {
    'diagnostico',
    'tratamiento',
    'sintomas',
    'fechaConsulta',
    'veterinario',
    'adjuntos',
    'tipoEvento',
    'nombreVacuna',
    'loteVacuna',
    'fechaVencimientoVacuna',
    'protocoloAnestesia',
    'productoDesparasitante',
    'fechaVencimientoDesparasitacion',
  };

  /// Retorna true si el campo es editable en este estado.
  ///
  /// Si el estado NO es finalizada, todos los campos son editables.
  bool isFieldEditable(String fieldName) {
    if (this != ConsultaEstado.finalizada) return true;
    return !blockedFieldsWhenFinalizada.contains(fieldName);
  }
}
