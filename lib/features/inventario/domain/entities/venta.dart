import 'package:meta/meta.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';
import 'package:veteproyecto/features/inventario/domain/entities/estado_venta.dart';
import 'package:veteproyecto/features/inventario/domain/entities/venta_item.dart';

@immutable
class Venta {
  final String? id;
  final String? propietarioId;
  final String usuarioId;
  final DateTime fechaVenta;
  final double total;
  final EstadoVenta estado;
  final MedioPago medioPago;
  final String? observaciones;
  final List<VentaItem> items;

  const Venta({
    this.id,
    this.propietarioId,
    required this.usuarioId,
    required this.fechaVenta,
    this.total = 0,
    this.estado = EstadoVenta.completada,
    this.medioPago = MedioPago.efectivo,
    this.observaciones,
    this.items = const [],
  });

  factory Venta.crear({
    String? propietarioId,
    required String usuarioId,
    List<VentaItem> items = const [],
    MedioPago medioPago = MedioPago.efectivo,
    String? observaciones,
  }) {
    return Venta(
      propietarioId: propietarioId,
      usuarioId: usuarioId,
      fechaVenta: DateTime.now(),
      items: items,
      medioPago: medioPago,
      observaciones: observaciones,
    );
  }

  Venta copyWith({String? id, MedioPago? medioPago}) => Venta(
        id: id ?? this.id,
        propietarioId: propietarioId,
        usuarioId: usuarioId,
        fechaVenta: fechaVenta,
        total: total,
        estado: estado,
        medioPago: medioPago ?? this.medioPago,
        observaciones: observaciones,
        items: items,
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Venta &&
        other.id == id &&
        other.propietarioId == propietarioId &&
        other.usuarioId == usuarioId &&
        other.fechaVenta == fechaVenta &&
        other.total == total &&
        other.estado == estado &&
        other.medioPago == medioPago &&
        other.observaciones == observaciones &&
        _mismosItems(other.items);
  }

  @override
  int get hashCode => Object.hash(
        id,
        propietarioId,
        usuarioId,
        fechaVenta,
        total,
        estado,
        medioPago,
        observaciones,
        Object.hashAll(items),
      );

  @override
  String toString() =>
      'Venta(id: $id, usuarioId: $usuarioId, propietarioId: $propietarioId, '
      'total: $total, estado: $estado, medioPago: $medioPago, items: $items)';

  bool _mismosItems(List<VentaItem> otros) {
    if (items.length != otros.length) return false;
    for (var indice = 0; indice < items.length; indice++) {
      if (items[indice] != otros[indice]) return false;
    }
    return true;
  }
}
