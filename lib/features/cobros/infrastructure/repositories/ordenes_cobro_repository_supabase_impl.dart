import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';

import '../../domain/entities/estado_orden_cobro.dart';
import '../../domain/entities/orden_cobro_item.dart';
import '../../domain/entities/orden_de_cobro.dart';
import '../../domain/entities/tipo_concepto_cobro.dart';
import '../../domain/exceptions/cobro_exceptions.dart';
import '../../domain/repositories/i_ordenes_cobro_repository.dart';

class OrdenesCobroRepositorySupabaseImpl implements IOrdenesCobroRepository {
  static const String tabla = 'ordenes_cobro';
  static const String tablaItems = 'ordenes_cobro_items';
  static const String _selectConItems = '*, items:$tablaItems(*)';

  final SupabaseClient _supabase;

  OrdenesCobroRepositorySupabaseImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  @override
  Future<OrdenDeCobro> crear(OrdenDeCobro orden) async {
    try {
      final fila = await _supabase
          .from(tabla)
          .insert({
            'turno_id': orden.turnoId,
            'consulta_id': orden.consultaId,
            'propietario_id': orden.propietarioId,
            'mascota_id': orden.mascotaId,
            'estado': orden.estado.wireValue,
            'medio_pago': orden.medioPago?.wireValue,
            'total': orden.total,
            'observaciones': orden.observaciones,
            'usuario_id': orden.usuarioId,
            'fecha_creacion': orden.fechaCreacion.toIso8601String(),
            'fecha_pago': orden.fechaPago?.toIso8601String(),
            'cae': orden.cae,
            'cae_vto': _fechaDia(orden.caeVencimiento),
            'punto_venta': orden.puntoVenta,
            'numero_comprobante': orden.numeroComprobante,
          })
          .select()
          .single();

      final ordenId = fila['id'] as String;
      final items = await _insertarItems(ordenId, orden.items);
      return _mapFila(fila, itemsOverride: items);
    } on PostgrestException catch (error) {
      throw CobroPersistenceException(error.message);
    }
  }

  @override
  Future<OrdenDeCobro> actualizar(OrdenDeCobro orden) async {
    final ordenId = orden.id;
    if (ordenId == null || ordenId.isEmpty) {
      throw const CobroPersistenceException(
        'La orden de cobro no tiene identificador',
      );
    }

    try {
      final fila = await _supabase
          .from(tabla)
          .update({
            'estado': orden.estado.wireValue,
            'medio_pago': orden.medioPago?.wireValue,
            'total': orden.total,
            'observaciones': orden.observaciones,
            'usuario_id': orden.usuarioId,
            'fecha_pago': orden.fechaPago?.toIso8601String(),
            'cae': orden.cae,
            'cae_vto': _fechaDia(orden.caeVencimiento),
            'punto_venta': orden.puntoVenta,
            'numero_comprobante': orden.numeroComprobante,
          })
          .eq('id', ordenId)
          .select()
          .single();

      return _mapFila(fila, itemsOverride: orden.items);
    } on PostgrestException catch (error) {
      throw CobroPersistenceException(error.message);
    }
  }

  @override
  Future<OrdenDeCobro> registrarComprobanteFiscal({
    required String ordenId,
    required String cae,
    required DateTime caeVencimiento,
    required int puntoVenta,
    required int numeroComprobante,
  }) async {
    try {
      await _supabase.from(tabla).update({
        'cae': cae.trim(),
        'cae_vto': _fechaDia(caeVencimiento),
        'punto_venta': puntoVenta,
        'numero_comprobante': numeroComprobante,
      }).eq('id', ordenId);

      final actualizada = await getById(ordenId);
      if (actualizada == null) {
        throw const CobroNoEncontradoException();
      }
      return actualizada;
    } on PostgrestException catch (error) {
      throw CobroPersistenceException(error.message);
    }
  }

  @override
  Future<OrdenDeCobro?> getById(String id) async {
    try {
      final fila = await _supabase
          .from(tabla)
          .select(_selectConItems)
          .eq('id', id)
          .maybeSingle();
      return fila == null ? null : _mapFila(fila);
    } on PostgrestException catch (error) {
      throw CobroPersistenceException(error.message);
    }
  }

  @override
  Future<List<OrdenDeCobro>> getByPropietario(String propietarioId) {
    return _consultarPor('propietario_id', propietarioId);
  }

  @override
  Future<List<OrdenDeCobro>> getByConsulta(String consultaId) {
    return _consultarPor('consulta_id', consultaId);
  }

  @override
  Future<List<OrdenDeCobro>> getByTurno(String turnoId) {
    return _consultarPor('turno_id', turnoId);
  }

  @override
  Future<List<OrdenDeCobro>> getRecientes({int limite = 50}) async {
    try {
      final filas = await _supabase
          .from(tabla)
          .select(_selectConItems)
          .order('fecha_creacion', ascending: false)
          .limit(limite);
      return (filas as List)
          .map((fila) => _mapFila(fila as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw CobroPersistenceException(error.message);
    }
  }

  Future<List<OrdenDeCobro>> _consultarPor(String columna, String valor) async {
    try {
      final filas = await _supabase
          .from(tabla)
          .select(_selectConItems)
          .eq(columna, valor)
          .order('fecha_creacion', ascending: false);
      return (filas as List)
          .map((fila) => _mapFila(fila as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw CobroPersistenceException(error.message);
    }
  }

  Future<List<OrdenCobroItem>> _insertarItems(
    String ordenId,
    List<OrdenCobroItem> items,
  ) async {
    if (items.isEmpty) return const [];

    final filas = await _supabase.from(tablaItems).insert([
      for (final item in items)
        {
          'orden_cobro_id': ordenId,
          'tipo': item.tipo.wireValue,
          'descripcion': item.descripcion,
          'cantidad': item.cantidad,
          'precio_unitario': item.precioUnitario,
        },
    ]).select();

    return (filas as List)
        .map((fila) => _mapItem(fila as Map<String, dynamic>))
        .toList();
  }

  OrdenDeCobro _mapFila(
    Map<String, dynamic> fila, {
    List<OrdenCobroItem>? itemsOverride,
  }) {
    return OrdenDeCobro(
      id: fila['id'] as String?,
      turnoId: fila['turno_id'] as String?,
      consultaId: fila['consulta_id'] as String?,
      propietarioId: fila['propietario_id'] as String? ?? '',
      mascotaId: fila['mascota_id'] as String?,
      estado: EstadoOrdenCobro.fromWire(fila['estado'] as String?),
      medioPago: _medioPago(fila['medio_pago'] as String?),
      items: itemsOverride ?? _items(fila['items']),
      observaciones: fila['observaciones'] as String?,
      usuarioId: fila['usuario_id'] as String?,
      fechaCreacion: _fecha(fila['fecha_creacion']) ?? DateTime.now(),
      fechaPago: _fecha(fila['fecha_pago']),
      cae: fila['cae'] as String?,
      caeVencimiento: _fecha(fila['cae_vto']),
      puntoVenta: _enteroONulo(fila['punto_venta']),
      numeroComprobante: _enteroONulo(fila['numero_comprobante']),
    );
  }

  List<OrdenCobroItem> _items(dynamic valor) {
    if (valor is! List) return const [];
    return valor.map((fila) => _mapItem(fila as Map<String, dynamic>)).toList();
  }

  OrdenCobroItem _mapItem(Map<String, dynamic> fila) {
    return OrdenCobroItem(
      id: fila['id'] as String?,
      tipo: TipoConceptoCobro.fromWire(fila['tipo'] as String?),
      descripcion: fila['descripcion'] as String? ?? '',
      cantidad: _entero(fila['cantidad']),
      precioUnitario: _decimal(fila['precio_unitario']),
    );
  }

  MedioPago? _medioPago(String? valor) {
    return valor == null || valor.isEmpty ? null : MedioPago.fromWire(valor);
  }

  int _entero(dynamic valor) => valor == null ? 1 : (valor as num).toInt();

  int? _enteroONulo(dynamic valor) =>
      valor == null ? null : (valor as num).toInt();

  double _decimal(dynamic valor) =>
      valor == null ? 0 : (valor as num).toDouble();

  DateTime? _fecha(dynamic valor) =>
      valor == null ? null : DateTime.tryParse(valor as String);

  static String? _fechaDia(DateTime? fecha) {
    if (fecha == null) return null;
    final y = fecha.year.toString().padLeft(4, '0');
    final m = fecha.month.toString().padLeft(2, '0');
    final d = fecha.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
