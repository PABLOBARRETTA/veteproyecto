/// Estados posibles de un turno veterinario.
enum TurnoEstado { pendiente, confirmado, cancelado, atendido, ausente }

/// Extension methods para TurnoEstado
extension TurnoEstadoExtension on TurnoEstado {
  /// Tabla de transiciones válidas (03-spec.md §3.2).
  /// Cancelado, Atendido y Ausente son estados terminales: sin salidas válidas.
  bool canTransitionTo(TurnoEstado nuevo) {
    switch (this) {
      case TurnoEstado.pendiente:
        return nuevo == TurnoEstado.confirmado || nuevo == TurnoEstado.cancelado;
      case TurnoEstado.confirmado:
        return nuevo == TurnoEstado.cancelado ||
            nuevo == TurnoEstado.atendido ||
            nuevo == TurnoEstado.ausente;
      case TurnoEstado.cancelado:
      case TurnoEstado.atendido:
      case TurnoEstado.ausente:
        return false;
    }
  }

  /// Retorna el label en español para mostrar en UI
  String get label {
    switch (this) {
      case TurnoEstado.pendiente:
        return 'Pendiente';
      case TurnoEstado.confirmado:
        return 'Confirmado';
      case TurnoEstado.cancelado:
        return 'Cancelado';
      case TurnoEstado.atendido:
        return 'Atendido';
      case TurnoEstado.ausente:
        return 'Ausente';
    }
  }

  /// Serializa el enum a string para persistencia
  String toJson() => name;

  /// Deserializa string a enum
  static TurnoEstado fromJson(String json) {
    switch (json) {
      case 'pendiente':
        return TurnoEstado.pendiente;
      case 'confirmado':
        return TurnoEstado.confirmado;
      case 'cancelado':
        return TurnoEstado.cancelado;
      case 'atendido':
        return TurnoEstado.atendido;
      case 'ausente':
        return TurnoEstado.ausente;
      default:
        throw ArgumentError('Estado de turno inválido: $json');
    }
  }
}
