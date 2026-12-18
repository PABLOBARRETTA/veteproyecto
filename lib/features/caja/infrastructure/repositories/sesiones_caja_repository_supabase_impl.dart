import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/estado_sesion_caja.dart';
import '../../domain/entities/sesion_caja.dart';
import '../../domain/exceptions/caja_exceptions.dart';
import '../../domain/repositories/i_sesiones_caja_repository.dart';

class SesionesCajaRepositorySupabaseImpl implements ISesionesCajaRepository {
  static const String tabla = 'sesiones_caja';

  final SupabaseClient _supabase;

  SesionesCajaRepositorySupabaseImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  @override
  Future<SesionCaja?> getActiva() async {
    try {
      final fila = await _supabase
          .from(tabla)
          .select()
          .eq('estado', EstadoSesionCaja.abierta.wireValue)
          .order('fecha_apertura', ascending: false)
          .limit(1)
          .maybeSingle();
      return fila == null ? null : _mapFila(fila);
    } on PostgrestException catch (error) {
      throw CajaPersistenceException(error.message);
    }
  }

  @override
  Future<SesionCaja?> getById(String id) async {
    try {
      final fila =
          await _supabase.from(tabla).select().eq('id', id).maybeSingle();
      return fila == null ? null : _mapFila(fila);
    } on PostgrestException catch (error) {
      throw CajaPersistenceException(error.message);
    }
  }

  @override
  Future<List<SesionCaja>> getHistorial({int limite = 30}) async {
    try {
      final filas = await _supabase
          .from(tabla)
          .select()
          .order('fecha_apertura', ascending: false)
          .limit(limite);
      return (filas as List)
          .map((fila) => _mapFila(fila as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (error) {
      throw CajaPersistenceException(error.message);
    }
  }

  @override
  Future<SesionCaja> abrir(SesionCaja sesion) async {
    try {
      final fila = await _supabase
          .from(tabla)
          .insert({
            'usuario_apertura_id': sesion.usuarioAperturaId,
            'estado': EstadoSesionCaja.abierta.wireValue,
            'saldo_inicial': sesion.saldoInicial,
            'observaciones': sesion.observaciones,
            'fecha_apertura': sesion.fechaApertura.toIso8601String(),
          })
          .select()
          .single();
      return _mapFila(fila);
    } on PostgrestException catch (error) {
      throw CajaPersistenceException(error.message);
    }
  }

  @override
  Future<SesionCaja> cerrar(SesionCaja sesion) async {
    final id = sesion.id;
    if (id == null) {
      throw const CajaPersistenceException(
        'No se puede cerrar una sesión sin id',
      );
    }
    try {
      final fila = await _supabase
          .from(tabla)
          .update({
            'estado': EstadoSesionCaja.cerrada.wireValue,
            'usuario_cierre_id': sesion.usuarioCierreId,
            'saldo_final_sistema': sesion.saldoFinalSistema,
            'saldo_final_declarado': sesion.saldoFinalDeclarado,
            'diferencia': sesion.diferencia,
            'observaciones': sesion.observaciones,
            'fecha_cierre':
                (sesion.fechaCierre ?? DateTime.now()).toIso8601String(),
          })
          .eq('id', id)
          .select()
          .single();
      return _mapFila(fila);
    } on PostgrestException catch (error) {
      throw CajaPersistenceException(error.message);
    }
  }

  SesionCaja _mapFila(Map<String, dynamic> fila) => SesionCaja(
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

  double _decimal(dynamic valor) =>
      valor == null ? 0 : (valor as num).toDouble();

  double? _decimalNullable(dynamic valor) =>
      valor == null ? null : (valor as num).toDouble();

  DateTime? _fecha(dynamic valor) =>
      valor == null ? null : DateTime.tryParse(valor as String);
}
