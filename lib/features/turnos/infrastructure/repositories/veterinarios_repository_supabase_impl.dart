import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/veterinario.dart';
import '../../domain/exceptions/turno_exceptions.dart';
import '../../domain/repositories/i_veterinarios_repository.dart';

/// Implementación de [IVeterinariosRepository] usando Supabase (nube).
///
/// La baja lógica y el manejo de `VeterinarioNotFoundException` replican el
/// comportamiento del repositorio Hive para no afectar a usecases ni páginas.
class VeterinariosRepositorySupabaseImpl implements IVeterinariosRepository {
  static const String tabla = 'veterinarios';

  final SupabaseClient _supabase;

  VeterinariosRepositorySupabaseImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  @override
  Future<void> create(Veterinario veterinario) async {
    await _supabase.from(tabla).insert(_mapVeterinario(veterinario));
  }

  @override
  Future<Veterinario?> getById(String id) async {
    final row = await _supabase.from(tabla).select().eq('id', id).maybeSingle();
    if (row == null) return null;
    return _mapRow(row);
  }

  @override
  Future<List<Veterinario>> getAll({bool soloActivos = true}) async {
    final response = await _supabase.from(tabla).select();
    final veterinarios = (response as List)
        .map((row) => _mapRow(row as Map<String, dynamic>))
        .toList();
    if (!soloActivos) return veterinarios;
    return veterinarios.where((v) => v.activo).toList();
  }

  @override
  Future<void> update(Veterinario veterinario) async {
    await _supabase
        .from(tabla)
        .update(_mapVeterinario(veterinario))
        .eq('id', veterinario.id);
  }

  @override
  Future<void> deactivate(String id) async {
    final veterinario = await getById(id);
    if (veterinario == null) throw VeterinarioNotFoundException(id);

    await _supabase.from(tabla).update({
      'activo': false,
      'fecha_baja': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  Map<String, dynamic> _mapVeterinario(Veterinario veterinario) => {
        'id': veterinario.id,
        'nombre': veterinario.nombre,
        'especialidad': veterinario.especialidad,
        'matricula': veterinario.matricula,
        'telefono': veterinario.telefono,
        'email': veterinario.email,
        'usuario_id': veterinario.usuarioId,
        'activo': veterinario.activo,
        'fecha_alta': veterinario.fechaAlta.toIso8601String(),
        'fecha_baja': veterinario.fechaBaja?.toIso8601String(),
      };

  Veterinario _mapRow(Map<String, dynamic> row) => Veterinario(
        id: row['id'] as String,
        nombre: row['nombre'] as String? ?? '',
        especialidad: row['especialidad'] as String?,
        matricula: row['matricula'] as String?,
        telefono: row['telefono'] as String?,
        email: row['email'] as String?,
        usuarioId: row['usuario_id'] as String?,
        activo: row['activo'] as bool? ?? true,
        fechaAlta: _fecha(row['fecha_alta']) ?? DateTime.now(),
        fechaBaja: _fecha(row['fecha_baja']),
      );

  DateTime? _fecha(dynamic valor) =>
      valor == null ? null : DateTime.parse(valor as String);
}
