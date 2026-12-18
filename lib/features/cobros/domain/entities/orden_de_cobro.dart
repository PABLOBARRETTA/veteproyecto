import 'package:meta/meta.dart';

import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';

import 'estado_orden_cobro.dart';
import 'orden_cobro_item.dart';

/// Orden de cobro asociada a un turno, una consulta o directamente a un
/// propietario. Agrupa conceptos (honorarios, medicamentos, vacunas) y su
/// estado de pago.
@immutable
class OrdenDeCobro {
  final String? id;
  final String? turnoId;
  final String? consultaId;
  final String propietarioId;
  final String? mascotaId;
  final EstadoOrdenCobro estado;
  final MedioPago? medioPago;
  final List<OrdenCobroItem> items;
  final String? observaciones;
  final String? usuarioId;
  final DateTime fechaCreacion;
  final DateTime? fechaPago;

  /// Datos fiscales del comprobante ARCA emitido para esta orden.
  ///
  /// Se guardan denormalizados para poder reimprimir el recibo como comprobante
  /// fiscal sin depender de otra tabla. Quedan en `null` mientras no se emita.
  final String? cae;
  final DateTime? caeVencimiento;
  final int? puntoVenta;
  final int? numeroComprobante;

  OrdenDeCobro({
    this.id,
    this.turnoId,
    this.consultaId,
    required String propietarioId,
    this.mascotaId,
    this.estado = EstadoOrdenCobro.pendiente,
    this.medioPago,
    required List<OrdenCobroItem> items,
    this.observaciones,
    this.usuarioId,
    DateTime? fechaCreacion,
    this.fechaPago,
    this.cae,
    this.caeVencimiento,
    this.puntoVenta,
    this.numeroComprobante,
  })  : propietarioId = propietarioId.trim(),
        items = List.unmodifiable(items),
        fechaCreacion = fechaCreacion ?? DateTime.now() {
    if (this.propietarioId.isEmpty) {
      throw ArgumentError('El propietario de la orden es obligatorio');
    }
    if (this.items.isEmpty) {
      throw ArgumentError('La orden debe tener al menos un concepto');
    }
  }

  double get total {
    final suma = items.fold<double>(0, (total, item) => total + item.subtotal);
    return (suma * 100).roundToDouble() / 100;
  }

  bool get estaPagada => estado == EstadoOrdenCobro.pagada;

  /// `true` cuando la orden ya tiene los datos mínimos de un comprobante ARCA.
  bool get tieneDatosFiscales =>
      (cae ?? '').trim().isNotEmpty && numeroComprobante != null;

  /// Número formateado estilo ARCA: `00003-00000042`.
  ///
  /// Devuelve `null` mientras no se haya informado el número de comprobante.
  String? get numeroComprobanteFormateado {
    final numero = numeroComprobante;
    if (numero == null) return null;
    final pv = (puntoVenta ?? 0).toString().padLeft(5, '0');
    return '$pv-${numero.toString().padLeft(8, '0')}';
  }

  OrdenDeCobro copyWith({
    String? id,
    EstadoOrdenCobro? estado,
    MedioPago? medioPago,
    String? observaciones,
    String? usuarioId,
    DateTime? fechaPago,
    String? cae,
    DateTime? caeVencimiento,
    int? puntoVenta,
    int? numeroComprobante,
    bool clearMedioPago = false,
    bool clearFechaPago = false,
    bool clearDatosFiscales = false,
  }) {
    return OrdenDeCobro(
      id: id ?? this.id,
      turnoId: turnoId,
      consultaId: consultaId,
      propietarioId: propietarioId,
      mascotaId: mascotaId,
      estado: estado ?? this.estado,
      medioPago: clearMedioPago ? null : (medioPago ?? this.medioPago),
      items: items,
      observaciones: observaciones ?? this.observaciones,
      usuarioId: usuarioId ?? this.usuarioId,
      fechaCreacion: fechaCreacion,
      fechaPago: clearFechaPago ? null : (fechaPago ?? this.fechaPago),
      cae: clearDatosFiscales ? null : (cae ?? this.cae),
      caeVencimiento:
          clearDatosFiscales ? null : (caeVencimiento ?? this.caeVencimiento),
      puntoVenta: clearDatosFiscales ? null : (puntoVenta ?? this.puntoVenta),
      numeroComprobante: clearDatosFiscales
          ? null
          : (numeroComprobante ?? this.numeroComprobante),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OrdenDeCobro &&
        other.id == id &&
        other.turnoId == turnoId &&
        other.consultaId == consultaId &&
        other.propietarioId == propietarioId &&
        other.mascotaId == mascotaId &&
        other.estado == estado &&
        other.medioPago == medioPago &&
        other.total == total &&
        other.observaciones == observaciones &&
        other.usuarioId == usuarioId &&
        other.fechaCreacion == fechaCreacion &&
        other.fechaPago == fechaPago &&
        other.cae == cae &&
        other.caeVencimiento == caeVencimiento &&
        other.puntoVenta == puntoVenta &&
        other.numeroComprobante == numeroComprobante;
  }

  @override
  int get hashCode => Object.hash(
        id,
        turnoId,
        consultaId,
        propietarioId,
        mascotaId,
        estado,
        medioPago,
        total,
        observaciones,
        usuarioId,
        fechaCreacion,
        fechaPago,
        cae,
        caeVencimiento,
        puntoVenta,
        numeroComprobante,
      );

  @override
  String toString() => 'OrdenDeCobro(id: $id, estado: $estado, total: $total, '
      'items: ${items.length}, numeroComprobante: $numeroComprobanteFormateado)';
}
