enum EstadoSesionCaja {
  abierta('abierta', 'Abierta'),
  cerrada('cerrada', 'Cerrada');

  const EstadoSesionCaja(this.wireValue, this.label);

  final String wireValue;
  final String label;

  static EstadoSesionCaja fromWire(String? valor) {
    if (valor == null) return EstadoSesionCaja.abierta;
    final normalizado = valor.trim().toLowerCase();
    for (final estado in EstadoSesionCaja.values) {
      if (estado.wireValue == normalizado) return estado;
    }
    return EstadoSesionCaja.abierta;
  }
}
