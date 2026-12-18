import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/venta.dart';
import '../../domain/exceptions/inventario_exceptions.dart';
import '../../domain/repositories/i_ventas_repository.dart';

class VentasRepositorySupabaseImpl implements IVentasRepository {
  static const String funcionRegistrarVenta = 'registrar_venta_atomica';

  final SupabaseClient _supabase;

  VentasRepositorySupabaseImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  @override
  Future<String> registrar(Venta venta) async {
    try {
      final respuesta = await _supabase.rpc(funcionRegistrarVenta, params: {
        'p_propietario_id': venta.propietarioId,
        'p_usuario_id': venta.usuarioId,
        'p_items': venta.items.map((item) => item.toJson()).toList(),
        'p_medio_pago': venta.medioPago.wireValue,
        'p_observaciones': venta.observaciones,
      });
      return respuesta as String;
    } on PostgrestException catch (error) {
      throw _mapearError(error);
    }
  }

  InventarioException _mapearError(PostgrestException error) {
    final mensaje = error.message;
    if (mensaje.contains('Stock insuficiente')) {
      return StockInsuficienteException(mensaje);
    }
    if (mensaje.contains('no está disponible') ||
        mensaje.contains('no existe') ||
        mensaje.contains('está vencido')) {
      return MedicamentoNoDisponibleException(mensaje);
    }
    return InventarioPersistenceException(mensaje);
  }
}
