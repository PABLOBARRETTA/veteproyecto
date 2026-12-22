import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/medicamento.dart';
import '../../domain/repositories/i_medicamentos_repository.dart';

class MedicamentosRepositorySupabaseImpl implements IMedicamentosRepository {
  static const String tabla = 'medicamentos';

  final SupabaseClient _supabase;

  MedicamentosRepositorySupabaseImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  @override
  Future<List<Medicamento>> getAll() async {
    final filas = await _supabase.from(tabla).select();
    final medicamentos = (filas as List)
        .map((fila) => _mapFila(fila as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.nombre.compareTo(b.nombre));
    return medicamentos;
  }

  @override
  Future<List<Medicamento>> getAllActivos() async {
    final filas = await _supabase.from(tabla).select().eq('activo', true);
    final medicamentos = (filas as List)
        .map((fila) => _mapFila(fila as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.nombre.compareTo(b.nombre));
    return medicamentos;
  }

  @override
  Future<Medicamento?> getById(String id) async {
    final fila = await _supabase.from(tabla).select().eq('id', id).maybeSingle();
    return fila == null ? null : _mapFila(fila);
  }

  @override
  Future<Medicamento?> getByCodigoBarras(String codigoBarras) async {
    final fila = await _supabase
        .from(tabla)
        .select()
        .eq('codigo_barras', codigoBarras.trim())
        .maybeSingle();
    return fila == null ? null : _mapFila(fila);
  }

  @override
  Future<Medicamento> create(Medicamento medicamento) async {
    await _supabase.from(tabla).insert(_mapMedicamento(medicamento));
    return medicamento;
  }

  @override
  Future<Medicamento> update(Medicamento medicamento) async {
    await _supabase
        .from(tabla)
        .update(_mapMedicamento(medicamento))
        .eq('id', medicamento.id);
    return medicamento;
  }

  @override
  Future<bool> darDeBaja(String id) async {
    if (await getById(id) == null) return false;
    await _supabase.from(tabla).update({
      'activo': false,
      'fecha_baja': DateTime.now().toIso8601String(),
    }).eq('id', id);
    return true;
  }

  @override
  Future<bool> reactivar(String id) async {
    if (await getById(id) == null) return false;
    await _supabase.from(tabla).update({
      'activo': true,
      'fecha_baja': null,
    }).eq('id', id);
    return true;
  }

  @override
  Future<void> actualizarPrecios(Map<String, double> precios) async {
    for (final entrada in precios.entries) {
      await _supabase
          .from(tabla)
          .update({'precio': entrada.value})
          .eq('id', entrada.key);
    }
  }

  Map<String, dynamic> _mapMedicamento(Medicamento medicamento) => {
        'id': medicamento.id,
        'nombre': medicamento.nombre,
        'descripcion': medicamento.descripcion,
        'laboratorio': medicamento.laboratorio,
        'presentacion': medicamento.presentacion,
        'codigo_barras': medicamento.codigoBarras,
        'costo_neto': medicamento.costoNeto,
        'porcentaje_flete': medicamento.porcentajeFlete,
        'porcentaje_ganancia': medicamento.porcentajeGanancia,
        'alicuota_iva': medicamento.alicuotaIva,
        'porcentaje_ingresos_brutos': medicamento.porcentajeIngresosBrutos,
        'precio': medicamento.precio,
        'stock': medicamento.stock,
        'stock_minimo': medicamento.stockMinimo,
        'fecha_vencimiento':
            medicamento.fechaVencimiento?.toIso8601String().substring(0, 10),
        'activo': medicamento.activo,
        'fecha_alta': medicamento.fechaAlta.toIso8601String(),
        'fecha_baja': medicamento.fechaBaja?.toIso8601String(),
      };

  Medicamento _mapFila(Map<String, dynamic> fila) => Medicamento(
        id: fila['id'] as String,
        nombre: fila['nombre'] as String? ?? '',
        descripcion: fila['descripcion'] as String?,
        laboratorio: fila['laboratorio'] as String?,
        presentacion: fila['presentacion'] as String?,
        codigoBarras: fila['codigo_barras'] as String?,
        costoNeto: _decimal(fila['costo_neto']),
        porcentajeFlete: _decimal(fila['porcentaje_flete']),
        porcentajeGanancia: _decimal(fila['porcentaje_ganancia']),
        alicuotaIva: fila['alicuota_iva'] == null ? 21 : _decimal(fila['alicuota_iva']),
        porcentajeIngresosBrutos: _decimal(fila['porcentaje_ingresos_brutos']),
        precio: _decimal(fila['precio']),
        stock: _entero(fila['stock']),
        stockMinimo: _entero(fila['stock_minimo']),
        fechaVencimiento: _fecha(fila['fecha_vencimiento']),
        activo: fila['activo'] as bool? ?? true,
        fechaAlta: _fecha(fila['fecha_alta']) ?? DateTime.now(),
        fechaBaja: _fecha(fila['fecha_baja']),
      );

  double _decimal(dynamic valor) => valor == null ? 0 : (valor as num).toDouble();

  int _entero(dynamic valor) => valor == null ? 0 : (valor as num).toInt();

  DateTime? _fecha(dynamic valor) =>
      valor == null ? null : DateTime.parse(valor as String);
}
