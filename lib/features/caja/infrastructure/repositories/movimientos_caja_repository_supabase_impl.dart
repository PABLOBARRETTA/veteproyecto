import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';

import '../../domain/entities/movimiento_caja.dart';
import '../../domain/exceptions/caja_exceptions.dart';
import '../../domain/repositories/i_movimientos_caja_repository.dart';

class MovimientosCajaRepositorySupabaseImpl
    implements IMovimientosCajaRepository {
  static const String tabla = 'movimientos_caja';

  final SupabaseClient _supabase;

  MovimientosCajaRepositorySupabaseImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  @override
  Future<MovimientoCaja> registrar(MovimientoCaja movimiento) async {
    try {
      final fila = await _supabase
          .from(tabla)
          .insert({
            'sesion_caja_id': movimiento.sesionCajaId,
            'tipo': movimiento.tipo.wireValue,
            'medio_pago': movimiento.medioPago.wireValue,
            'monto': movimiento.monto,
            'concepto': movimiento.concepto,
            'venta_id': movimiento.ventaId,
            'orden_cobro_id': movimiento.ordenCobroId,
            'usuario_id': movimiento.usuarioId,
            'fecha': movimiento.fecha.toIso8601String(),
          })
          .select()
          .single();
      return _mapFila(fila);
    } on PostgrestException catch (error) {
      throw CajaPersistenceException(error.message);
    }
  }

  @override
  Future<List<MovimientoCaja>> getBySesion(String sesionCajaId) async {
    try {
      final filas = await _supabase
          .from(tabla)
          .select()
          .eq('sesion_caja_id', sesionCajaId)
          .order('fecha', ascending: true);
      return (filas as List)
          .map((fila) => _mapFila(fila as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw CajaPersistenceException(error.message);
    }
  }

  MovimientoCaja _mapFila(Map<String, dynamic> fila) => MovimientoCaja(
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

  double _decimal(dynamic valor) =>
      valor == null ? 0 : (valor as num).toDouble();

  DateTime? _fecha(dynamic valor) =>
      valor == null ? null : DateTime.tryParse(valor as String);
}
