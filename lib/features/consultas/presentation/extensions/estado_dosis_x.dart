import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';

/// Mapeo de color de UI para [EstadoDosis] (fuera del dominio).
extension EstadoDosisX on EstadoDosis {
  /// Retorna el color asociado al estado según Kanagawa Dragon palette
  Color color(VeteColors veteColors) {
    switch (this) {
      case EstadoDosis.alDia:
        return veteColors.success;
      case EstadoDosis.proxima:
        return veteColors.warning;
      case EstadoDosis.vencida:
        return veteColors.error;
      case EstadoDosis.sinFecha:
        return veteColors.textSecondary;
    }
  }
}
