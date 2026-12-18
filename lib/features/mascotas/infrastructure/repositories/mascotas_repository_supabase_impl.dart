import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/enums.dart';
import '../../domain/entities/mascota.dart';
import '../../domain/repositories/i_mascotas_repository.dart';

/// Implementación de [IMascotasRepository] usando Supabase (nube).
///
/// Replica la semántica del repositorio Hive: baja lógica, orden por nombre,
/// filtros sobre mascotas activas y `getByPropietarioId` incluye inactivas.
class MascotasRepositorySupabaseImpl implements IMascotasRepository {
  static const String tabla = 'mascotas';

  /// Select con JOIN al dueño (tabla `propietarios`, FK `propietario_id`).
  /// El alias `propietarios` expone `{ nombre, apellido, dni }` anidado.
  static const String _selectConPropietario =
      '*, propietarios:propietario_id (nombre, apellido, dni)';

  final SupabaseClient _supabase;

  MascotasRepositorySupabaseImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  @override
  Future<List<Mascota>> getAll() async {
    final mascotas = await _getTodas();
    return mascotas.where((m) => m.estado).toList()
      ..sort((a, b) => a.nombre.compareTo(b.nombre));
  }

  @override
  Future<List<Mascota>> getAllIncludingInactive() async {
    final mascotas = await _getTodas();
    return mascotas.toList()
      ..sort((a, b) =>
          a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
  }

  @override
  Future<Mascota?> getById(String id) async {
    final row = await _supabase
        .from(tabla)
        .select(_selectConPropietario)
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    return _mapRow(row);
  }

  @override
  Future<List<Mascota>> getByPropietario(String propietarioId) async {
    final mascotas = await _getTodas();
    return mascotas
        .where((m) => m.propietarioId == propietarioId && m.estado)
        .toList();
  }

  @override
  Future<List<Mascota>> getByPropietarioId(String propietarioId) async {
    final mascotas = await _getTodas();
    return mascotas.where((m) => m.propietarioId == propietarioId).toList();
  }

  @override
  Future<List<Mascota>> searchByNombre(String query) async {
    final mascotas = await getAll();
    final termino = query.toLowerCase();
    return mascotas
        .where((m) => m.nombre.toLowerCase().contains(termino))
        .toList();
  }

  @override
  Future<List<Mascota>> filterByEspecie(Especie especie) async {
    final mascotas = await getAll();
    return mascotas.where((m) => m.especie == especie).toList();
  }

  @override
  Future<Mascota> create(Mascota mascota) async {
    await _supabase.from(tabla).insert(_mapMascota(mascota));
    return mascota;
  }

  @override
  Future<Mascota> update(Mascota mascota) async {
    await _supabase.from(tabla).update(_mapMascota(mascota)).eq('id', mascota.id);
    return mascota;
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

  Future<List<Mascota>> _getTodas() async {
    final response = await _supabase.from(tabla).select(_selectConPropietario);
    return (response as List)
        .map((row) => _mapRow(row as Map<String, dynamic>))
        .toList();
  }

  Map<String, dynamic> _mapMascota(Mascota mascota) => {
        'id': mascota.id,
        'nombre': mascota.nombre,
        'especie': mascota.especie.name,
        'raza': mascota.raza,
        'sexo': mascota.sexo.name,
        'fecha_nacimiento': mascota.fechaNacimiento?.toIso8601String(),
        'peso': mascota.peso,
        'foto': mascota.foto,
        'propietario_id': mascota.propietarioId,
        'estado': mascota.estado,
        'fecha_alta': mascota.fechaAlta.toIso8601String(),
        'fecha_baja': mascota.fechaBaja?.toIso8601String(),
      };

  Mascota _mapRow(Map<String, dynamic> row) {
    final propietario = _mapPropietarioEmbed(row['propietarios']);
    return Mascota(
      id: row['id'] as String,
      nombre: row['nombre'] as String? ?? '',
      especie: Especie.values.firstWhere(
        (e) => e.name == row['especie'],
        orElse: () => Especie.otro,
      ),
      sexo: Sexo.values.firstWhere(
        (e) => e.name == row['sexo'],
        orElse: () => Sexo.macho,
      ),
      fechaNacimiento: _fecha(row['fecha_nacimiento']),
      peso: (row['peso'] as num?)?.toDouble(),
      foto: row['foto'] as String?,
      propietarioId: row['propietario_id'] as String? ?? '',
      estado: row['estado'] as bool? ?? true,
      fechaAlta: _fecha(row['fecha_alta']) ?? DateTime.now(),
      fechaBaja: _fecha(row['fecha_baja']),
      propietarioNombre: propietario?['nombre'] as String?,
      propietarioApellido: propietario?['apellido'] as String?,
      propietarioDni: propietario?['dni'] as String?,
    );
  }

  /// Extrae el objeto embebido del JOIN. PostgREST devuelve un `Map` para
  /// relaciones many-to-one, pero toleramos `List` y ausencia del campo.
  Map<String, dynamic>? _mapPropietarioEmbed(dynamic embed) {
    if (embed is Map) return embed.cast<String, dynamic>();
    if (embed is List && embed.isNotEmpty && embed.first is Map) {
      return (embed.first as Map).cast<String, dynamic>();
    }
    return null;
  }

  DateTime? _fecha(dynamic valor) =>
      valor == null ? null : DateTime.parse(valor as String);
}
