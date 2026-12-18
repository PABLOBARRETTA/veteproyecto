import 'package:veteproyecto/features/caja/domain/entities/movimiento_caja.dart';
import 'package:veteproyecto/features/caja/domain/entities/sesion_caja.dart';
import 'package:veteproyecto/features/reportes/domain/models/registro_orden_cobro.dart';

/// Contrato de lectura de las fuentes financieras que alimentan el dashboard.
///
/// Todas las consultas usan el rango semiabierto `[inicio, fin)` sobre la fecha
/// relevante de cada tabla: `movimientos_caja.fecha`,
/// `ordenes_cobro.fecha_creacion` y `sesiones_caja.fecha_apertura`.
abstract interface class IReportesFinancierosRepository {
  Future<List<MovimientoCaja>> getMovimientosEnRango(
    DateTime inicio,
    DateTime fin,
  );

  Future<List<RegistroOrdenCobro>> getOrdenesEnRango(
    DateTime inicio,
    DateTime fin,
  );

  Future<List<SesionCaja>> getSesionesCerradasEnRango(
    DateTime inicio,
    DateTime fin,
  );
}
