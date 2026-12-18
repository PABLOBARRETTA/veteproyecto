import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/comprobante_fiscal.dart';
import '../../domain/repositories/i_comprobantes_repository.dart';
import '../../../inventario/domain/entities/factura_arca.dart';

class ComprobantesRepositorySupabaseImpl implements IComprobantesRepository {
  static const String tabla = 'comprobantes_fiscales';
  static const String funcionRegistrar = 'registrar_comprobante_fiscal';

  final SupabaseClient _supabase;

  ComprobantesRepositorySupabaseImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  @override
  Future<ComprobanteFiscal> registrar(ComprobanteFiscal comprobante) async {
    final respuesta = await _supabase.rpc(funcionRegistrar, params: {
      'p_venta_id': comprobante.ventaId,
      'p_tipo_comprobante': comprobante.tipo.name,
      'p_tipo_codigo': comprobante.tipo.codigoAfip,
      'p_punto_venta': comprobante.puntoVenta,
      'p_numero': comprobante.numero,
      'p_cae': comprobante.cae,
      'p_cae_vto': _fechaDia(comprobante.caeVencimiento),
      'p_cuit_emisor': comprobante.cuitEmisor,
      'p_condicion_iva_emisor': comprobante.condicionIvaEmisor,
      'p_importe_neto': comprobante.importeNeto,
      'p_importe_iva': comprobante.importeIva,
      'p_importe_total': comprobante.importeTotal,
      'p_observaciones': comprobante.observaciones,
      'p_fecha_emision': comprobante.fechaEmision.toIso8601String(),
    });
    return comprobante.copyWith(id: respuesta as String?);
  }

  @override
  Future<ComprobanteFiscal?> getByVenta(String ventaId) async {
    final fila = await _supabase
        .from(tabla)
        .select()
        .eq('venta_id', ventaId)
        .maybeSingle();
    return fila == null ? null : _mapFila(fila);
  }

  @override
  Future<List<ComprobanteFiscal>> getRecientes({int limite = 50}) async {
    final filas = await _supabase
        .from(tabla)
        .select()
        .order('fecha_emision', ascending: false)
        .limit(limite);
    return (filas as List)
        .map((fila) => _mapFila(fila as Map<String, dynamic>))
        .toList();
  }

  ComprobanteFiscal _mapFila(Map<String, dynamic> fila) => ComprobanteFiscal(
        id: fila['id'] as String?,
        ventaId: fila['venta_id'] as String,
        tipo: _tipo(fila['tipo_comprobante'] as String?),
        puntoVenta: _entero(fila['punto_venta']),
        numero: _entero(fila['numero']),
        cae: fila['cae'] as String? ?? '',
        caeVencimiento: _fecha(fila['cae_vto']) ?? DateTime.now(),
        cuitEmisor: fila['cuit_emisor'] as String? ?? '',
        condicionIvaEmisor: fila['condicion_iva_emisor'] as String? ?? '',
        importeNeto: _decimal(fila['importe_neto']),
        importeIva: _decimal(fila['importe_iva']),
        importeTotal: _decimal(fila['importe_total']),
        observaciones: fila['observaciones'] as String?,
        fechaEmision: _fecha(fila['fecha_emision']) ?? DateTime.now(),
      );

  TipoComprobanteArca _tipo(String? valor) {
    for (final tipo in TipoComprobanteArca.values) {
      if (tipo.name == valor) return tipo;
    }
    return TipoComprobanteArca.facturaC;
  }

  static String _fechaDia(DateTime fecha) {
    final y = fecha.year.toString().padLeft(4, '0');
    final m = fecha.month.toString().padLeft(2, '0');
    final d = fecha.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  double _decimal(dynamic valor) =>
      valor == null ? 0 : (valor as num).toDouble();

  int _entero(dynamic valor) => valor == null ? 0 : (valor as num).toInt();

  DateTime? _fecha(dynamic valor) =>
      valor == null ? null : DateTime.tryParse(valor as String);
}
