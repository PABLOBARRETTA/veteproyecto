/// Calcula el precio de venta de un [Medicamento] a partir de su costeo.
///
/// Replica en Dart la fórmula del trigger `calcular_precio_medicamento`
/// (ver `supabase/migrations/20261127010000_costeo_medicamentos.sql`), para
/// que el formulario de alta/edición pueda previsualizar el precio antes de
/// guardar. El servidor sigue siendo la fuente de verdad (el trigger
/// recalcula `precio` en cada insert/update); si se cambia el orden de la
/// cadena acá, hay que actualizar también la función SQL para que no se
/// desincronicen.
///
/// Orden de la cadena (markup sobre costo neto): costoNeto -> + flete ->
/// + ganancia -> + (IVA + Ingresos Brutos) al final.
///
/// IVA e Ingresos Brutos NO se componen entre sí (no se multiplica uno
/// sobre el resultado del otro): ambos se calculan sobre la misma base,
/// el precio neto de venta (costo + flete + ganancia), por eso se suman
/// como alícuotas antes de aplicarse juntos. Encadenarlos multiplicativamente
/// aplicaría Ingresos Brutos también sobre el IVA, lo cual sería un error
/// de "impuesto sobre impuesto".
abstract final class CalculadoraPrecioMedicamento {
  static double calcular({
    required double costoNeto,
    required double porcentajeFlete,
    required double porcentajeGanancia,
    required double alicuotaIva,
    double porcentajeIngresosBrutos = 0,
  }) {
    final costoConFlete = costoNeto * (1 + porcentajeFlete / 100);
    final precioNetoVenta = costoConFlete * (1 + porcentajeGanancia / 100);
    final alicuotaTotal = (alicuotaIva + porcentajeIngresosBrutos) / 100;
    final precioFinal = precioNetoVenta * (1 + alicuotaTotal);
    return double.parse(precioFinal.toStringAsFixed(2));
  }
}
