/// Tipos de concepto que puede incluir una orden de cobro.
enum TipoConceptoCobro {
  honorarios('honorarios', 'Honorarios'),
  medicamentos('medicamentos', 'Medicamentos'),
  vacunas('vacunas', 'Vacunas');

  const TipoConceptoCobro(this.wireValue, this.label);

  final String wireValue;
  final String label;

  static TipoConceptoCobro fromWire(String? valor) {
    if (valor == null) return TipoConceptoCobro.honorarios;
    final normalizado = valor.trim().toLowerCase();
    for (final tipo in TipoConceptoCobro.values) {
      if (tipo.wireValue == normalizado) return tipo;
    }
    return TipoConceptoCobro.honorarios;
  }
}
