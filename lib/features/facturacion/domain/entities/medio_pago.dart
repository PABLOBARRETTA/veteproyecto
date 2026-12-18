/// Medios de pago aceptados por la veterinaria para ventas y movimientos de
/// caja. El [wireValue] viaja en snake_case hacia Supabase.
enum MedioPago {
  efectivo('efectivo', 'Efectivo'),
  tarjetaDebito('tarjeta_debito', 'Tarjeta de débito'),
  tarjetaCredito('tarjeta_credito', 'Tarjeta de crédito'),
  transferencia('transferencia', 'Transferencia'),
  mercadoPago('mercado_pago', 'Mercado Pago');

  const MedioPago(this.wireValue, this.label);

  final String wireValue;
  final String label;

  bool get esEfectivo => this == MedioPago.efectivo;

  static MedioPago fromWire(String? valor) {
    if (valor == null) return MedioPago.efectivo;
    final normalizado = valor.trim().toLowerCase();
    for (final medio in MedioPago.values) {
      if (medio.wireValue == normalizado) return medio;
    }
    return MedioPago.efectivo;
  }
}
