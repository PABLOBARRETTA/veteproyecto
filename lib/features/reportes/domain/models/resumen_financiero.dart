import 'package:meta/meta.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';

/// Atención cobrada agrupada por profesional dentro del período.
@immutable
class AtencionProfesional {
  /// Identificador del usuario/veterinario que atendió los cobros.
  final String profesionalId;

  /// Nombre legible para la UI (o el mismo id si no se pudo resolver).
  final String nombre;

  /// Cantidad de órdenes de cobro no anuladas registradas por el profesional.
  final int atenciones;

  /// Monto efectivamente cobrado (órdenes pagadas) por el profesional.
  final double montoCobrado;

  const AtencionProfesional({
    required this.profesionalId,
    required this.nombre,
    required this.atenciones,
    required this.montoCobrado,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AtencionProfesional &&
        other.profesionalId == profesionalId &&
        other.nombre == nombre &&
        other.atenciones == atenciones &&
        other.montoCobrado == montoCobrado;
  }

  @override
  int get hashCode =>
      Object.hash(profesionalId, nombre, atenciones, montoCobrado);

  @override
  String toString() => 'AtencionProfesional(profesionalId: $profesionalId, '
      'nombre: $nombre, atenciones: $atenciones, '
      'montoCobrado: $montoCobrado)';
}

/// Resumen de las órdenes de cobro del período, agrupadas por estado.
@immutable
class ResumenComprobantes {
  final int total;
  final int pagadas;
  final int pendientes;
  final int anuladas;
  final double montoPagado;
  final double montoPendiente;

  const ResumenComprobantes({
    this.total = 0,
    this.pagadas = 0,
    this.pendientes = 0,
    this.anuladas = 0,
    this.montoPagado = 0,
    this.montoPendiente = 0,
  });

  bool get sinDatos => total == 0;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ResumenComprobantes &&
        other.total == total &&
        other.pagadas == pagadas &&
        other.pendientes == pendientes &&
        other.anuladas == anuladas &&
        other.montoPagado == montoPagado &&
        other.montoPendiente == montoPendiente;
  }

  @override
  int get hashCode => Object.hash(
        total,
        pagadas,
        pendientes,
        anuladas,
        montoPagado,
        montoPendiente,
      );

  @override
  String toString() => 'ResumenComprobantes(total: $total, pagadas: $pagadas, '
      'pendientes: $pendientes, anuladas: $anuladas, '
      'montoPagado: $montoPagado, montoPendiente: $montoPendiente)';
}

/// Agregación financiera de solo lectura que alimenta el dashboard de reportes.
///
/// Consolida los movimientos de caja (ingresos/egresos y medios de pago), las
/// órdenes de cobro (atenciones por profesional y comprobantes) y las sesiones
/// de caja cerradas (arqueo) para el período analizado.
@immutable
class ResumenFinanciero {
  final PeriodoReporte periodo;

  /// Suma de movimientos de caja de tipo ingreso.
  final double ingresosTotales;

  /// Suma de movimientos de caja de tipo egreso.
  final double egresosTotales;

  /// Ingresos agrupados por medio de pago (solo movimientos de ingreso).
  final Map<MedioPago, double> ingresosPorMedioPago;

  /// Atenciones no anuladas agrupadas por profesional, ordenadas por cantidad.
  final List<AtencionProfesional> atencionesPorProfesional;

  /// Resumen de órdenes de cobro por estado y montos.
  final ResumenComprobantes comprobantes;

  /// Cantidad de sesiones de caja cerradas abiertas dentro del período.
  final int sesionesCajaCerradas;

  /// Suma de las diferencias de arqueo de las sesiones cerradas del período.
  final double diferenciaArqueo;

  const ResumenFinanciero({
    required this.periodo,
    this.ingresosTotales = 0,
    this.egresosTotales = 0,
    this.ingresosPorMedioPago = const {},
    this.atencionesPorProfesional = const [],
    this.comprobantes = const ResumenComprobantes(),
    this.sesionesCajaCerradas = 0,
    this.diferenciaArqueo = 0,
  });

  double get balance => ingresosTotales - egresosTotales;

  /// `true` cuando el período no registra movimientos ni comprobantes.
  bool get sinActividad =>
      ingresosTotales == 0 && egresosTotales == 0 && comprobantes.sinDatos;

  bool get sinMediosPago =>
      ingresosPorMedioPago.values.every((valor) => valor <= 0);

  bool get sinAtenciones =>
      atencionesPorProfesional.isEmpty ||
      atencionesPorProfesional.every((atencion) => atencion.atenciones == 0);

  @override
  String toString() => 'ResumenFinanciero(ingresosTotales: $ingresosTotales, '
      'egresosTotales: $egresosTotales, balance: $balance, '
      'comprobantes: $comprobantes)';
}
