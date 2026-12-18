import 'package:meta/meta.dart';

import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';

enum TipoMovimientoCaja {
  ingreso('ingreso', 'Ingreso', 1),
  egreso('egreso', 'Egreso', -1);

  const TipoMovimientoCaja(this.wireValue, this.label, this.signo);

  final String wireValue;
  final String label;
  final int signo;

  static TipoMovimientoCaja fromWire(String? valor) {
    if (valor == null) return TipoMovimientoCaja.ingreso;
    final normalizado = valor.trim().toLowerCase();
    for (final tipo in TipoMovimientoCaja.values) {
      if (tipo.wireValue == normalizado) return tipo;
    }
    return TipoMovimientoCaja.ingreso;
  }
}

/// Movimiento de caja: entrada o salida de dinero dentro de una sesión.
@immutable
class MovimientoCaja {
  final String? id;
  final String sesionCajaId;
  final TipoMovimientoCaja tipo;
  final MedioPago medioPago;
  final double monto;
  final String? concepto;
  final String? ventaId;
  final String? ordenCobroId;
  final String usuarioId;
  final DateTime fecha;

  const MovimientoCaja({
    this.id,
    required this.sesionCajaId,
    required this.tipo,
    this.medioPago = MedioPago.efectivo,
    required this.monto,
    this.concepto,
    this.ventaId,
    this.ordenCobroId,
    required this.usuarioId,
    required this.fecha,
  });

  factory MovimientoCaja.ingreso({
    required String sesionCajaId,
    required String usuarioId,
    required double monto,
    MedioPago medioPago = MedioPago.efectivo,
    String? concepto,
    String? ventaId,
    String? ordenCobroId,
    DateTime? fecha,
  }) {
    return MovimientoCaja(
      sesionCajaId: sesionCajaId,
      usuarioId: usuarioId,
      tipo: TipoMovimientoCaja.ingreso,
      medioPago: medioPago,
      monto: monto,
      concepto: concepto,
      ventaId: ventaId,
      ordenCobroId: ordenCobroId,
      fecha: fecha ?? DateTime.now(),
    );
  }

  factory MovimientoCaja.egreso({
    required String sesionCajaId,
    required String usuarioId,
    required double monto,
    MedioPago medioPago = MedioPago.efectivo,
    String? concepto,
    String? ventaId,
    String? ordenCobroId,
    DateTime? fecha,
  }) {
    return MovimientoCaja(
      sesionCajaId: sesionCajaId,
      usuarioId: usuarioId,
      tipo: TipoMovimientoCaja.egreso,
      medioPago: medioPago,
      monto: monto,
      concepto: concepto,
      ventaId: ventaId,
      ordenCobroId: ordenCobroId,
      fecha: fecha ?? DateTime.now(),
    );
  }

  bool get esIngreso => tipo == TipoMovimientoCaja.ingreso;
  bool get esEgreso => tipo == TipoMovimientoCaja.egreso;

  /// Monto con signo: positivo para ingresos, negativo para egresos.
  double get montoConSigno => monto * tipo.signo;

  MovimientoCaja copyWith({String? id}) => MovimientoCaja(
        id: id ?? this.id,
        sesionCajaId: sesionCajaId,
        tipo: tipo,
        medioPago: medioPago,
        monto: monto,
        concepto: concepto,
        ventaId: ventaId,
        ordenCobroId: ordenCobroId,
        usuarioId: usuarioId,
        fecha: fecha,
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MovimientoCaja &&
        other.id == id &&
        other.sesionCajaId == sesionCajaId &&
        other.tipo == tipo &&
        other.medioPago == medioPago &&
        other.monto == monto &&
        other.concepto == concepto &&
        other.ventaId == ventaId &&
        other.ordenCobroId == ordenCobroId &&
        other.usuarioId == usuarioId &&
        other.fecha == fecha;
  }

  @override
  int get hashCode => Object.hash(
        id,
        sesionCajaId,
        tipo,
        medioPago,
        monto,
        concepto,
        ventaId,
        ordenCobroId,
        usuarioId,
        fecha,
      );

  @override
  String toString() =>
      'MovimientoCaja(id: $id, sesionCajaId: $sesionCajaId, tipo: $tipo, '
      'medioPago: $medioPago, monto: $monto)';
}
