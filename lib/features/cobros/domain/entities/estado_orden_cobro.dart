/// Estados posibles de una orden de cobro.
enum EstadoOrdenCobro {
  pendiente('pendiente', 'Pendiente'),
  pagada('pagada', 'Pagada'),
  anulada('anulada', 'Anulada');

  const EstadoOrdenCobro(this.wireValue, this.label);

  final String wireValue;
  final String label;

  static EstadoOrdenCobro fromWire(String? valor) {
    if (valor == null) return EstadoOrdenCobro.pendiente;
    final normalizado = valor.trim().toLowerCase();
    for (final estado in EstadoOrdenCobro.values) {
      if (estado.wireValue == normalizado) return estado;
    }
    return EstadoOrdenCobro.pendiente;
  }
}
