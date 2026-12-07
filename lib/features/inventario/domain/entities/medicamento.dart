import 'package:meta/meta.dart';
import 'package:uuid/uuid.dart';
import 'package:veteproyecto/features/inventario/domain/services/calculadora_precio_medicamento.dart';

@immutable
class Medicamento {
  final String id;
  final String nombre;
  final String? descripcion;
  final String? laboratorio;
  final String? presentacion;
  final String? codigoBarras;

  /// Costo de compra sin IVA (dato base del costeo). No confundir con
  /// [precio], que es el precio de venta calculado.
  final double costoNeto;
  final double porcentajeFlete;
  final double porcentajeGanancia;
  final double alicuotaIva;

  /// Alícuota de Ingresos Brutos (IIBB, varía por provincia/categoría).
  /// Se suma a [alicuotaIva] sobre la misma base (precio neto de venta) al
  /// calcular [precio] — ver [CalculadoraPrecioMedicamento].
  final double porcentajeIngresosBrutos;

  /// Precio final de venta. Se recalcula en el servidor (trigger
  /// `medicamentos_calcular_precio`, ver `supabase/migrations/
  /// 20261127010000_costeo_medicamentos.sql`) a partir de costoNeto/flete/
  /// ganancia/IVA — no se edita directamente desde la UI.
  final double precio;

  final int stock;
  final int stockMinimo;
  final DateTime? fechaVencimiento;
  final bool activo;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;

  const Medicamento({
    required this.id,
    required this.nombre,
    this.descripcion,
    this.laboratorio,
    this.presentacion,
    this.codigoBarras,
    this.costoNeto = 0,
    this.porcentajeFlete = 0,
    this.porcentajeGanancia = 0,
    this.alicuotaIva = 21,
    this.porcentajeIngresosBrutos = 0,
    this.precio = 0,
    this.stock = 0,
    this.stockMinimo = 0,
    this.fechaVencimiento,
    this.activo = true,
    required this.fechaAlta,
    this.fechaBaja,
  });

  factory Medicamento.create({
    required String nombre,
    String? descripcion,
    String? laboratorio,
    String? presentacion,
    String? codigoBarras,
    double costoNeto = 0,
    double porcentajeFlete = 0,
    double porcentajeGanancia = 0,
    double alicuotaIva = 21,
    double porcentajeIngresosBrutos = 0,
    int stock = 0,
    int stockMinimo = 0,
    DateTime? fechaVencimiento,
  }) {
    return Medicamento(
      id: const Uuid().v4(),
      nombre: nombre,
      descripcion: descripcion,
      laboratorio: laboratorio,
      presentacion: presentacion,
      codigoBarras: codigoBarras,
      costoNeto: costoNeto,
      porcentajeFlete: porcentajeFlete,
      porcentajeGanancia: porcentajeGanancia,
      alicuotaIva: alicuotaIva,
      porcentajeIngresosBrutos: porcentajeIngresosBrutos,
      precio: CalculadoraPrecioMedicamento.calcular(
        costoNeto: costoNeto,
        porcentajeFlete: porcentajeFlete,
        porcentajeGanancia: porcentajeGanancia,
        alicuotaIva: alicuotaIva,
        porcentajeIngresosBrutos: porcentajeIngresosBrutos,
      ),
      stock: stock,
      stockMinimo: stockMinimo,
      fechaVencimiento: fechaVencimiento,
      fechaAlta: DateTime.now(),
    );
  }

  /// Costo bruto (con IVA) derivado, solo para mostrar en UI — no se
  /// persiste como columna propia para evitar desincronización con
  /// [costoNeto]/[alicuotaIva].
  double get costoConIva => costoNeto * (1 + alicuotaIva / 100);

  Medicamento copyWith({
    String? nombre,
    String? descripcion,
    String? laboratorio,
    String? presentacion,
    String? codigoBarras,
    double? costoNeto,
    double? porcentajeFlete,
    double? porcentajeGanancia,
    double? alicuotaIva,
    double? porcentajeIngresosBrutos,
    double? precio,
    int? stock,
    int? stockMinimo,
    DateTime? fechaVencimiento,
    bool? activo,
    DateTime? fechaBaja,
  }) {
    return Medicamento(
      id: id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      laboratorio: laboratorio ?? this.laboratorio,
      presentacion: presentacion ?? this.presentacion,
      codigoBarras: codigoBarras ?? this.codigoBarras,
      costoNeto: costoNeto ?? this.costoNeto,
      porcentajeFlete: porcentajeFlete ?? this.porcentajeFlete,
      porcentajeGanancia: porcentajeGanancia ?? this.porcentajeGanancia,
      alicuotaIva: alicuotaIva ?? this.alicuotaIva,
      porcentajeIngresosBrutos:
          porcentajeIngresosBrutos ?? this.porcentajeIngresosBrutos,
      precio: precio ?? this.precio,
      stock: stock ?? this.stock,
      stockMinimo: stockMinimo ?? this.stockMinimo,
      fechaVencimiento: fechaVencimiento ?? this.fechaVencimiento,
      activo: activo ?? this.activo,
      fechaAlta: fechaAlta,
      fechaBaja: fechaBaja ?? this.fechaBaja,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Medicamento &&
        other.id == id &&
        other.nombre == nombre &&
        other.descripcion == descripcion &&
        other.laboratorio == laboratorio &&
        other.presentacion == presentacion &&
        other.codigoBarras == codigoBarras &&
        other.costoNeto == costoNeto &&
        other.porcentajeFlete == porcentajeFlete &&
        other.porcentajeGanancia == porcentajeGanancia &&
        other.alicuotaIva == alicuotaIva &&
        other.porcentajeIngresosBrutos == porcentajeIngresosBrutos &&
        other.precio == precio &&
        other.stock == stock &&
        other.stockMinimo == stockMinimo &&
        other.fechaVencimiento == fechaVencimiento &&
        other.activo == activo &&
        other.fechaAlta == fechaAlta &&
        other.fechaBaja == fechaBaja;
  }

  @override
  int get hashCode => Object.hash(
        id,
        nombre,
        descripcion,
        laboratorio,
        presentacion,
        codigoBarras,
        costoNeto,
        porcentajeFlete,
        porcentajeGanancia,
        alicuotaIva,
        porcentajeIngresosBrutos,
        precio,
        stock,
        stockMinimo,
        fechaVencimiento,
        activo,
        fechaAlta,
        fechaBaja,
      );

  @override
  String toString() =>
      'Medicamento(id: $id, nombre: $nombre, codigoBarras: $codigoBarras, '
      'costoNeto: $costoNeto, precio: $precio, stock: $stock, activo: $activo)';
}
