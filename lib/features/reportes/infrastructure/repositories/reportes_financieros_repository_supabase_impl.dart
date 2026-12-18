import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:veteproyecto/features/caja/domain/entities/estado_sesion_caja.dart';
import 'package:veteproyecto/features/caja/domain/entities/movimiento_caja.dart';
import 'package:veteproyecto/features/caja/domain/entities/sesion_caja.dart';
import 'package:veteproyecto/features/cobros/domain/entities/estado_orden_cobro.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';
import 'package:veteproyecto/features/reportes/domain/models/registro_orden_cobro.dart';
import 'package:veteproyecto/features/reportes/domain/repositories/i_reportes_financieros_repository.dart';

/// Lectura de las tablas financieras para el dashboard de reportes.
///
/// Reutiliza las entidades de caja (`MovimientoCaja`, `SesionCaja`) y una
/// proyección liviana de las órdenes de cobro (`RegistroOrdenCobro`) para
/// consolidar métricas sin duplicar la lógica de escritura de esos módulos.
class ReportesFinancierosRepositorySupabaseImpl
    implements IReportesFinancierosRepository {
  static const String tablaMovimientos = 'movimientos_caja';
  static const String tablaOrdenes = 'ordenes_cobro';
  static const String tablaSesiones = 'sesiones_caja';

  final SupabaseClient _supabase;

  ReportesFinancierosRepositorySupabaseImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  @override
  Future<List<MovimientoCaja>> getMovimientosEnRango(
    DateTime inicio,
    DateTime fin,
  ) async {
    final filas = await _supabase
        .from(tablaMovimientos)
        .select()
        .gte('fecha', inicio.toIso8601String())
        .lt('fecha', fin.toIso8601String())
        .order('fecha', ascending: true);
    return (filas as List)
        .map((fila) => _mapMovimiento(fila as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<RegistroOrdenCobro>> getOrdenesEnRango(
    DateTime inicio,
    DateTime fin,
  ) async {
    final filas = await _supabase
        .from(tablaOrdenes)
        .select()
        .gte('fecha_creacion', inicio.toIso8601String())
        .lt('fecha_creacion', fin.toIso8601String())
        .order('fecha_creacion', ascending: true);
    return (filas as List)
        .map((fila) => _mapOrden(fila as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<SesionCaja>> getSesionesCerradasEnRango(
    DateTime inicio,
    DateTime fin,
  ) async {
    final filas = await _supabase
        .from(tablaSesiones)
        .select()
        .eq('estado', EstadoSesionCaja.cerrada.wireValue)
        .gte('fecha_apertura', inicio.toIso8601String())
        .lt('fecha_apertura', fin.toIso8601String())
        .order('fecha_apertura', ascending: true);
    return (filas as List)
        .map((fila) => _mapSesion(fila as Map<String, dynamic>))
        .toList();
  }

  MovimientoCaja _mapMovimiento(Map<String, dynamic> fila) => MovimientoCaja(
        id: fila['id'] as String?,
        sesionCajaId: fila['sesion_caja_id'] as String? ?? '',
        tipo: TipoMovimientoCaja.fromWire(fila['tipo'] as String?),
        medioPago: MedioPago.fromWire(fila['medio_pago'] as String?),
        monto: _decimal(fila['monto']),
        concepto: fila['concepto'] as String?,
        ventaId: fila['venta_id'] as String?,
        ordenCobroId: fila['orden_cobro_id'] as String?,
        usuarioId: fila['usuario_id'] as String? ?? '',
        fecha: _fecha(fila['fecha']) ?? DateTime.now(),
      );

  RegistroOrdenCobro _mapOrden(Map<String, dynamic> fila) => RegistroOrdenCobro(
        id: fila['id'] as String?,
        usuarioId: fila['usuario_id'] as String?,
        estado: EstadoOrdenCobro.fromWire(fila['estado'] as String?),
        medioPago: _medioPago(fila['medio_pago'] as String?),
        total: _decimal(fila['total']),
        fechaCreacion: _fecha(fila['fecha_creacion']) ?? DateTime.now(),
        fechaPago: _fecha(fila['fecha_pago']),
      );

  SesionCaja _mapSesion(Map<String, dynamic> fila) => SesionCaja(
        id: fila['id'] as String?,
        usuarioAperturaId: fila['usuario_apertura_id'] as String? ?? '',
        usuarioCierreId: fila['usuario_cierre_id'] as String?,
        estado: EstadoSesionCaja.fromWire(fila['estado'] as String?),
        saldoInicial: _decimal(fila['saldo_inicial']),
        saldoFinalSistema: _decimalNullable(fila['saldo_final_sistema']),
        saldoFinalDeclarado: _decimalNullable(fila['saldo_final_declarado']),
        diferencia: _decimalNullable(fila['diferencia']),
        observaciones: fila['observaciones'] as String?,
        fechaApertura: _fecha(fila['fecha_apertura']) ?? DateTime.now(),
        fechaCierre: _fecha(fila['fecha_cierre']),
      );

  MedioPago? _medioPago(String? valor) {
    if (valor == null || valor.trim().isEmpty) return null;
    return MedioPago.fromWire(valor);
  }

  double _decimal(dynamic valor) =>
      valor == null ? 0 : (valor as num).toDouble();

  double? _decimalNullable(dynamic valor) =>
      valor == null ? null : (valor as num).toDouble();

  DateTime? _fecha(dynamic valor) =>
      valor == null ? null : DateTime.tryParse(valor as String);
}
