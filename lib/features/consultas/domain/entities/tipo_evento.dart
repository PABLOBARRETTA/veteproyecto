/// Tipos de evento clínico para una consulta veterinaria
enum TipoEvento {
  /// Atención clínica general
  consultaGeneral,

  /// Aplicación de vacuna
  vacunacion,

  /// Intervención quirúrgica
  cirugia,

  /// Aplicación de antiparasitario
  desparasitacion,
}

/// Extension methods de dominio para TipoEvento (sin dependencias de UI)
extension TipoEventoExtension on TipoEvento {
  /// Retorna el label en español para mostrar en UI
  String get label {
    switch (this) {
      case TipoEvento.consultaGeneral:
        return 'Consulta General';
      case TipoEvento.vacunacion:
        return 'Vacunación';
      case TipoEvento.cirugia:
        return 'Cirugía';
      case TipoEvento.desparasitacion:
        return 'Desparasitación';
    }
  }

  /// Serializa el enum a string para persistencia
  String toJson() => name;

  /// Deserializa string a enum con retrocompatibilidad:
  /// registros legacy sin tipo de evento (null o valor desconocido)
  /// se interpretan como consultaGeneral (REQ-022)
  static TipoEvento fromJson(String? json) {
    switch (json) {
      case 'vacunacion':
        return TipoEvento.vacunacion;
      case 'cirugia':
        return TipoEvento.cirugia;
      case 'desparasitacion':
        return TipoEvento.desparasitacion;
      default:
        return TipoEvento.consultaGeneral;
    }
  }
}
