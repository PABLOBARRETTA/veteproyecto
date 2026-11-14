import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';

/// Estado calculado de una dosis de vacuna según su próxima aplicación
enum EstadoDosis {
  /// Dosis aplicada y con próxima fecha fuera de la ventana de anticipación
  alDia,

  /// Próxima dosis dentro de la ventana de anticipación
  proxima,

  /// Próxima dosis ya vencida
  vencida,

  /// Vacunación sin próxima dosis registrada
  sinFecha,
}

/// Extension methods para EstadoDosis
extension EstadoDosisExtension on EstadoDosis {
  /// Retorna el label en español para mostrar en UI
  String get label {
    switch (this) {
      case EstadoDosis.alDia:
        return 'Al día';
      case EstadoDosis.proxima:
        return 'Próxima';
      case EstadoDosis.vencida:
        return 'Vencida';
      case EstadoDosis.sinFecha:
        return 'Sin fecha';
    }
  }

  /// Retorna el color asociado al estado según Kanagawa Dragon palette
  Color color(VeteColors veteColors) {
    switch (this) {
      case EstadoDosis.alDia:
        return veteColors.success; // Verde
      case EstadoDosis.proxima:
        return veteColors.warning; // Naranja
      case EstadoDosis.vencida:
        return veteColors.error; // Rojo
      case EstadoDosis.sinFecha:
        return veteColors.textSecondary; // Gris
    }
  }
}
