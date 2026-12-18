import 'package:meta/meta.dart';

import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';

import 'movimiento_caja.dart';
import 'sesion_caja.dart';

/// Resultado del arqueo de una sesión de caja.
///
/// [saldoEsperado] surge de `saldoInicial + ingresos - egresos`.
/// [saldoContado] es el dinero que el usuario declara haber contado.
/// [diferencia] = `saldoContado - saldoEsperado` (negativo = faltante).
@immutable
class ArqueoCaja {
  final String sesionCajaId;
  final double saldoInicial;
  final double totalIngresos;
  final double totalEgresos;
  final double? saldoContado;
  final Map<MedioPago, double> totalesPorMedioPago;

  const ArqueoCaja({
    required this.sesionCajaId,
    required this.saldoInicial,
    required this.totalIngresos,
    required this.totalEgresos,
    this.saldoContado,
    this.totalesPorMedioPago = const {},
  });

  factory ArqueoCaja.calcular({
    required SesionCaja sesion,
    required List<MovimientoCaja> movimientos,
    double? saldoContado,
  }) {
    var ingresos = 0.0;
    var egresos = 0.0;
    final porMedio = <MedioPago, double>{};
    for (final movimiento in movimientos) {
      if (movimiento.esIngreso) {
        ingresos += movimiento.monto;
      } else {
        egresos += movimiento.monto;
      }
      porMedio.update(
        movimiento.medioPago,
        (valor) => valor + movimiento.montoConSigno,
        ifAbsent: () => movimiento.montoConSigno,
      );
    }
    return ArqueoCaja(
      sesionCajaId: sesion.id ?? '',
      saldoInicial: sesion.saldoInicial,
      totalIngresos: _round2(ingresos),
      totalEgresos: _round2(egresos),
      saldoContado: saldoContado,
      totalesPorMedioPago: {
        for (final entry in porMedio.entries) entry.key: _round2(entry.value),
      },
    );
  }

  double get saldoEsperado =>
      _round2(saldoInicial + totalIngresos - totalEgresos);

  double? get diferencia =>
      saldoContado == null ? null : _round2(saldoContado! - saldoEsperado);

  bool get hayDiferencia => (diferencia ?? 0).abs() >= 0.01;

  static double _round2(double valor) =>
      double.parse(valor.toStringAsFixed(2));

  @override
  String toString() =>
      'ArqueoCaja(sesionCajaId: $sesionCajaId, saldoInicial: $saldoInicial, '
      'ingresos: $totalIngresos, egresos: $totalEgresos, '
      'saldoEsperado: $saldoEsperado, saldoContado: $saldoContado, '
      'diferencia: $diferencia)';
}
