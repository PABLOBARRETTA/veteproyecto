import 'package:meta/meta.dart';

import 'tipo_concepto_cobro.dart';

/// Concepto individual incluido en una orden de cobro.
@immutable
class OrdenCobroItem {
  final String? id;
  final TipoConceptoCobro tipo;
  final String descripcion;
  final int cantidad;
  final double precioUnitario;

  OrdenCobroItem({
    this.id,
    required this.tipo,
    required String descripcion,
    this.cantidad = 1,
    this.precioUnitario = 0,
  }) : descripcion = descripcion.trim() {
    if (this.descripcion.isEmpty) {
      throw ArgumentError('La descripción del concepto es obligatoria');
    }
    if (cantidad <= 0) {
      throw ArgumentError('La cantidad debe ser mayor a cero');
    }
    if (precioUnitario < 0) {
      throw ArgumentError('El precio no puede ser negativo');
    }
  }

  double get subtotal => cantidad * precioUnitario;

  OrdenCobroItem copyWith({
    String? id,
    TipoConceptoCobro? tipo,
    String? descripcion,
    int? cantidad,
    double? precioUnitario,
  }) {
    return OrdenCobroItem(
      id: id ?? this.id,
      tipo: tipo ?? this.tipo,
      descripcion: descripcion ?? this.descripcion,
      cantidad: cantidad ?? this.cantidad,
      precioUnitario: precioUnitario ?? this.precioUnitario,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OrdenCobroItem &&
        other.id == id &&
        other.tipo == tipo &&
        other.descripcion == descripcion &&
        other.cantidad == cantidad &&
        other.precioUnitario == precioUnitario;
  }

  @override
  int get hashCode =>
      Object.hash(id, tipo, descripcion, cantidad, precioUnitario);

  @override
  String toString() => 'OrdenCobroItem(descripcion: $descripcion, '
      'cantidad: $cantidad, precioUnitario: $precioUnitario)';
}
