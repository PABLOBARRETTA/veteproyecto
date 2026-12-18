import 'package:veteproyecto/features/cobros/domain/entities/estado_orden_cobro.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_financiero.dart';
import 'package:veteproyecto/features/reportes/domain/repositories/i_reportes_financieros_repository.dart';

/// Consolida las métricas financieras del período (ingresos, medios de pago,
/// atenciones por profesional y comprobantes).
///
/// Lee cada fuente una sola vez y agrega en memoria. El rango es semiabierto
/// `[inicio, fin)`; se vuelve a validar con [PeriodoReporte.contiene] para
/// blindar la agregación frente a bordes de fecha.
class ObtenerResumenFinancieroUseCase {
  final IReportesFinancierosRepository _repository;

  const ObtenerResumenFinancieroUseCase(this._repository);

  Future<ResumenFinanciero> call(
    PeriodoReporte periodo, {
    Map<String, String> nombresProfesionales = const {},
  }) async {
    final movimientos = await _repository.getMovimientosEnRango(
      periodo.inicio,
      periodo.fin,
    );
    final ordenes = await _repository.getOrdenesEnRango(
      periodo.inicio,
      periodo.fin,
    );
    final sesiones = await _repository.getSesionesCerradasEnRango(
      periodo.inicio,
      periodo.fin,
    );

    var ingresos = 0.0;
    var egresos = 0.0;
    final ingresosPorMedio = <MedioPago, double>{
      for (final medio in MedioPago.values) medio: 0,
    };

    for (final movimiento in movimientos) {
      if (!periodo.contiene(movimiento.fecha)) continue;
      if (movimiento.esIngreso) {
        ingresos += movimiento.monto;
        ingresosPorMedio[movimiento.medioPago] =
            (ingresosPorMedio[movimiento.medioPago] ?? 0) + movimiento.monto;
      } else {
        egresos += movimiento.monto;
      }
    }

    final acumuladoPorProfesional = <String, _AcumuladoProfesional>{};
    var pagadas = 0;
    var pendientes = 0;
    var anuladas = 0;
    var montoPagado = 0.0;
    var montoPendiente = 0.0;

    for (final orden in ordenes) {
      if (!periodo.contiene(orden.fechaCreacion)) continue;

      switch (orden.estado) {
        case EstadoOrdenCobro.pagada:
          pagadas++;
          montoPagado += orden.total;
          break;
        case EstadoOrdenCobro.pendiente:
          pendientes++;
          montoPendiente += orden.total;
          break;
        case EstadoOrdenCobro.anulada:
          anuladas++;
          break;
      }

      if (orden.estaAnulada) continue;

      final id = orden.usuarioId?.trim();
      final profesionalId = (id == null || id.isEmpty) ? 'sin-asignar' : id;
      final acumulado = acumuladoPorProfesional.putIfAbsent(
        profesionalId,
        () => _AcumuladoProfesional(profesionalId),
      );
      acumulado.atenciones++;
      if (orden.estaPagada) acumulado.montoCobrado += orden.total;
    }

    final atenciones = acumuladoPorProfesional.values
        .map(
          (acumulado) => AtencionProfesional(
            profesionalId: acumulado.profesionalId,
            nombre: _nombreProfesional(
              acumulado.profesionalId,
              nombresProfesionales,
            ),
            atenciones: acumulado.atenciones,
            montoCobrado: _redondear(acumulado.montoCobrado),
          ),
        )
        .toList()
      ..sort((a, b) {
        final porAtenciones = b.atenciones.compareTo(a.atenciones);
        if (porAtenciones != 0) return porAtenciones;
        return a.nombre.compareTo(b.nombre);
      });

    final diferenciaArqueo = sesiones.fold<double>(
      0,
      (total, sesion) => total + (sesion.diferencia ?? 0),
    );

    return ResumenFinanciero(
      periodo: periodo,
      ingresosTotales: _redondear(ingresos),
      egresosTotales: _redondear(egresos),
      ingresosPorMedioPago: {
        for (final entry in ingresosPorMedio.entries)
          entry.key: _redondear(entry.value),
      },
      atencionesPorProfesional: atenciones,
      comprobantes: ResumenComprobantes(
        total: pagadas + pendientes + anuladas,
        pagadas: pagadas,
        pendientes: pendientes,
        anuladas: anuladas,
        montoPagado: _redondear(montoPagado),
        montoPendiente: _redondear(montoPendiente),
      ),
      sesionesCajaCerradas: sesiones.length,
      diferenciaArqueo: _redondear(diferenciaArqueo),
    );
  }

  String _nombreProfesional(
    String profesionalId,
    Map<String, String> nombresProfesionales,
  ) {
    if (profesionalId == 'sin-asignar') return 'Sin asignar';
    final nombre = nombresProfesionales[profesionalId]?.trim();
    return (nombre == null || nombre.isEmpty) ? profesionalId : nombre;
  }

  double _redondear(double valor) => (valor * 100).roundToDouble() / 100;
}

class _AcumuladoProfesional {
  final String profesionalId;
  int atenciones = 0;
  double montoCobrado = 0;

  _AcumuladoProfesional(this.profesionalId);
}
