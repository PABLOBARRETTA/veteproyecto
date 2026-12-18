import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/enums.dart';
import '../../domain/entities/propietario.dart';
import '../../domain/repositories/i_propietarios_repository.dart';

/// Implementación de [IPropietariosRepository] usando Supabase (nube).
///
/// Mantiene la semántica del repositorio Hive: baja lógica, orden por nombre y
/// búsqueda por nombre o apellido sobre propietarios activos.
class PropietariosRepositorySupabaseImpl implements IPropietariosRepository {
  static const String tabla = 'propietarios';

  final SupabaseClient _supabase;

  PropietariosRepositorySupabaseImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  @override
  Future<List<Propietario>> getAll() async {
    final propietarios = await _getTodos();
    return propietarios.where((p) => p.estado).toList()
      ..sort((a, b) => a.nombre.compareTo(b.nombre));
  }

  @override
  Future<List<Propietario>> getAllIncludingInactive() async {
    final propietarios = await _getTodos();
    return propietarios.toList()
      ..sort((a, b) =>
          a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
  }

  @override
  Future<Propietario?> getById(String id) async {
    final row =
        await _supabase.from(tabla).select().eq('id', id).maybeSingle();
    if (row == null) return null;
    return _mapRow(row);
  }

  @override
  Future<List<Propietario>> searchByNombre(String query) async {
    final propietarios = await getAll();
    final termino = query.toLowerCase();
    return propietarios
        .where((p) =>
            p.nombre.toLowerCase().contains(termino) ||
            p.apellido.toLowerCase().contains(termino))
        .toList();
  }

  @override
  Future<Propietario> create(Propietario propietario) async {
    await _supabase.from(tabla).insert(_mapPropietario(propietario));
    return propietario;
  }

  @override
  Future<Propietario> update(Propietario propietario) async {
    await _supabase
        .from(tabla)
        .update(_mapPropietario(propietario))
        .eq('id', propietario.id);
    return propietario;
  }

  @override
  Future<bool> delete(String id) async {
    if (await getById(id) == null) return false;
    await _supabase.from(tabla).update({
      'estado': false,
      'fecha_baja': DateTime.now().toIso8601String(),
    }).eq('id', id);
    return true;
  }

  @override
  Future<bool> reactivate(String id) async {
    if (await getById(id) == null) return false;
    await _supabase.from(tabla).update({
      'estado': true,
      'fecha_baja': null,
    }).eq('id', id);
    return true;
  }

  @override
  Future<int> count() async => (await getAll()).length;

  Future<List<Propietario>> _getTodos() async {
    final response = await _supabase.from(tabla).select();
    return (response as List)
        .map((row) => _mapRow(row as Map<String, dynamic>))
        .toList();
  }

  Map<String, dynamic> _mapPropietario(Propietario propietario) => {
        'id': propietario.id,
        'nombre': propietario.nombre,
        'apellido': propietario.apellido,
        'dni': propietario.dni,
        'telefono': propietario.telefono,
        'email': propietario.email,
        'direccion': propietario.direccion,
        'cuit': propietario.cuit,
        'condicion_iva': propietario.condicionIva?.name,
        'estado': propietario.estado,
        'fecha_alta': propietario.fechaAlta.toIso8601String(),
        'fecha_baja': propietario.fechaBaja?.toIso8601String(),
      };

  Propietario _mapRow(Map<String, dynamic> row) => Propietario(
        id: row['id'] as String,
        nombre: row['nombre'] as String? ?? '',
        apellido: row['apellido'] as String? ?? '',
        dni: row['dni'] as String?,
        telefono: row['telefono'] as String? ?? '',
        email: row['email'] as String?,
        direccion: row['direccion'] as String?,
        cuit: row['cuit'] as String?,
        condicionIva: _condicionIva(row['condicion_iva'] as String?),
        estado: row['estado'] as bool? ?? true,
        fechaAlta: _fecha(row['fecha_alta']) ?? DateTime.now(),
        fechaBaja: _fecha(row['fecha_baja']),
      );

  CondicionIva? _condicionIva(String? valor) {
    if (valor == null) return null;
    for (final condicion in CondicionIva.values) {
      if (condicion.name == valor) return condicion;
    }
    return null;
  }

  DateTime? _fecha(dynamic valor) =>
      valor == null ? null : DateTime.parse(valor as String);
}
