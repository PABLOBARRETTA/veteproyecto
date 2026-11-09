import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';

/// Estados posibles de una consulta veterinaria
enum ConsultaEstado {
  /// Consulta agendada pero no iniciada
  pendiente,

  /// Consulta en progreso
  enCurso,

  /// Consulta completada
  finalizada,
}

/// Extension methods para ConsultaEstado
extension ConsultaEstadoExtension on ConsultaEstado {
  /// Retorna el label en español para mostrar en UI
  String get label {
    switch (this) {
      case ConsultaEstado.pendiente:
        return 'Pendiente';
      case ConsultaEstado.enCurso:
        return 'En Curso';
      case ConsultaEstado.finalizada:
        return 'Finalizada';
    }
  }

  /// Retorna el color asociado al estado según Kanagawa Dragon palette
  Color color(VeteColors veteColors) {
    switch (this) {
      case ConsultaEstado.pendiente:
        return veteColors.warning; // Amarillo
      case ConsultaEstado.enCurso:
        return veteColors.info; // Azul
      case ConsultaEstado.finalizada:
        return veteColors.success; // Verde
    }
  }

  /// Serializa el enum a string para persistencia
  String toJson() => name;

  /// Deserializa string a enum
  static ConsultaEstado fromJson(String json) {
    switch (json) {
      case 'pendiente':
        return ConsultaEstado.pendiente;
      case 'enCurso':
        return ConsultaEstado.enCurso;
      case 'finalizada':
        return ConsultaEstado.finalizada;
      default:
        throw ArgumentError('Estado de consulta inválido: $json');
    }
  }
}
