import 'package:meta/meta.dart';
import 'package:veteproyecto/features/cobros/domain/entities/estado_orden_cobro.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';

/// Proyección liviana de una fila de `ordenes_cobro` para consolidar reportes.
///
/// No incluye los conceptos ([OrdenCobroItem]) porque el dashboard financiero
/// solo necesita los agregados por estado, profesional y monto. Así se evita
/// forzar la carga de items que la entidad de dominio completa exige.
@immutable
class RegistroOrdenCobro {
  final String? id;
  final String? usuarioId;
  final EstadoOrdenCobro estado;
  final MedioPago? medioPago;
  final double total;
  final DateTime fechaCreacion;
  final DateTime? fechaPago;

  const RegistroOrdenCobro({
    this.id,
    this.usuarioId,
    required this.estado,
    this.medioPago,
    required this.total,
    required this.fechaCreacion,
    this.fechaPago,
  });

  bool get estaPagada => estado == EstadoOrdenCobro.pagada;

  bool get estaAnulada => estado == EstadoOrdenCobro.anulada;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RegistroOrdenCobro &&
        other.id == id &&
        other.usuarioId == usuarioId &&
        other.estado == estado &&
        other.medioPago == medioPago &&
        other.total == total &&
        other.fechaCreacion == fechaCreacion &&
        other.fechaPago == fechaPago;
  }

  @override
  int get hashCode => Object.hash(
        id,
        usuarioId,
        estado,
        medioPago,
        total,
        fechaCreacion,
        fechaPago,
      );

  @override
  String toString() => 'RegistroOrdenCobro(id: $id, estado: ${estado.name}, '
      'usuarioId: $usuarioId, total: $total)';
}
