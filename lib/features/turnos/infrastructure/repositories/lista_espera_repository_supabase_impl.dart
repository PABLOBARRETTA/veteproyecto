import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/lista_espera_entry.dart';
import '../../domain/entities/lista_espera_estado.dart';
import '../../domain/exceptions/turno_exceptions.dart';
import '../../domain/repositories/i_lista_espera_repository.dart';

/// Implementación de [IListaEsperaRepository] usando Supabase (nube).
///
/// Reemplaza al DAO Hive (local, por dispositivo) para que la lista de
/// espera se comparta en tiempo real entre varios dispositivos (recepción y
/// veterinarios viendo la misma cola simultáneamente).
class ListaEsperaRepositorySupabaseImpl implements IListaEsperaRepository {
  static const String tabla = 'lista_espera';

  final SupabaseClient _supabase;

  ListaEsperaRepositorySupabaseImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  @override
  Future<void> create(ListaEsperaEntry entry) async {
    await _supabase.from(tabla).insert(_mapEntry(entry));
  }

  @override
  Future<ListaEsperaEntry?> getById(String id) async {
    final row =
        await _supabase.from(tabla).select().eq('id', id).maybeSingle();
    if (row == null) return null;
    return _mapRow(row);
  }

  @override
  Future<void> update(ListaEsperaEntry entry) async {
    if (await getById(entry.id) == null) {
      throw ListaEsperaEntryNotFoundException(entry.id);
    }
    final data = _mapEntry(entry)..remove('id');
    await _supabase.from(tabla).update(data).eq('id', entry.id);
  }

  @override
  Future<List<ListaEsperaEntry>> getCandidatos({String? veterinarioId}) async {
    final response = await _supabase
        .from(tabla)
        .select()
        .eq('estado', ListaEsperaEstado.esperando.name)
        .order('fecha_solicitud', ascending: true);

    final candidatos = (response as List)
        .map((row) => _mapRow(row as Map<String, dynamic>))
        .toList();

    if (veterinarioId == null) return candidatos;

    return candidatos
        .where((e) =>
            e.veterinarioId == null || e.veterinarioId == veterinarioId)
        .toList();
  }

  @override
  Future<void> marcarPromovida(String id) async {
    await _actualizarEstado(id, ListaEsperaEstado.promovida);
  }

  @override
  Future<void> cancelar(String id) async {
    await _actualizarEstado(id, ListaEsperaEstado.cancelada);
  }

  Future<void> _actualizarEstado(
    String id,
    ListaEsperaEstado nuevoEstado,
  ) async {
    if (await getById(id) == null) {
      throw ListaEsperaEntryNotFoundException(id);
    }
    await _supabase
        .from(tabla)
        .update({'estado': nuevoEstado.name}).eq('id', id);
  }

  Map<String, dynamic> _mapEntry(ListaEsperaEntry entry) => {
        'id': entry.id,
        'mascota_id': entry.mascotaId,
        'veterinario_id': entry.veterinarioId,
        'motivo': entry.motivo,
        'fecha_solicitud': entry.fechaSolicitud.toIso8601String(),
        'estado': entry.estado.name,
        'observaciones': entry.observaciones,
      };

  ListaEsperaEntry _mapRow(Map<String, dynamic> row) => ListaEsperaEntry(
        id: row['id'] as String,
        mascotaId: row['mascota_id'] as String,
        veterinarioId: row['veterinario_id'] as String?,
        motivo: row['motivo'] as String? ?? '',
        fechaSolicitud: DateTime.parse(row['fecha_solicitud'] as String),
        estado: ListaEsperaEstadoExtension.fromJson(row['estado'] as String),
        observaciones: row['observaciones'] as String?,
      );
}