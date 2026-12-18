import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';

/// Mapeo de color de UI para [TipoEvento] (fuera del dominio).
extension TipoEventoX on TipoEvento {
  /// Retorna el color asociado al tipo según Kanagawa Dragon palette
  Color color(VeteColors veteColors) {
    switch (this) {
      case TipoEvento.consultaGeneral:
        return veteColors.info;
      case TipoEvento.vacunacion:
        return veteColors.success;
      case TipoEvento.cirugia:
        return veteColors.error;
      case TipoEvento.desparasitacion:
        return veteColors.warning;
    }
  }
}
