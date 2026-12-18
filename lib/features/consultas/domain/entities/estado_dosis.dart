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

/// Extension methods de dominio para EstadoDosis (sin dependencias de UI)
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
}
