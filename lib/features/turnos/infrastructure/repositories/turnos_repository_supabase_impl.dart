import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/turno.dart';
import '../../domain/entities/turno_estado.dart';
import '../../domain/exceptions/turno_exceptions.dart';
import '../../domain/repositories/i_turnos_repository.dart';
import '../../domain/usecases/validate_turno_overlap_usecase.dart';

/// Implementación de [ITurnosRepository] usando Supabase (nube).
///
/// Conserva la verificación defensiva de solapamiento de `TurnosRepositoryImpl`
/// y la semántica estricta de intersección `[inicio, fin)` del DAO Hive.
class TurnosRepositorySupabaseImpl implements ITurnosRepository {
  static const String tabla = 'turnos';

  final SupabaseClient _supabase;
  final ValidateTurnoOverlapUseCase _validateOverlap;

  TurnosRepositorySupabaseImpl({
    SupabaseClient? supabase,
    ValidateTurnoOverlapUseCase? validateOverlap,
  })  : _supabase = supabase ?? Supabase.instance.client,
        _validateOverlap = validateOverlap ?? ValidateTurnoOverlapUseCase();

  @override
  Future<void> create(Turno turno) async {
    await _validarSolapamiento(turno);
    await _supabase.from(tabla).insert(_mapTurno(turno));
  }

  @override
  Future<Turno?> getById(String id) async {
    final row = await _supabase.from(tabla).select().eq('id', id).maybeSingle();
    if (row == null) return null;
    return _mapRow(row);
  }

  @override
  Future<List<Turno>> getTurnosByRangoFecha(DateTime inicio, DateTime fin) async {
    final turnos = await _getTodos();
    return turnos
        .where((t) =>
            t.fechaHoraInicio.isBefore(fin) && inicio.isBefore(t.fechaHoraFin))
        .toList();
  }

  @override
  Future<List<Turno>> getTurnosByVeterinario(String veterinarioId) async {
    final response = await _supabase
        .from(tabla)
        .select()
        .eq('veterinario_id', veterinarioId);
    return _mapFilas(response);
  }

  @override
  Future<List<Turno>> getTurnosByMascotaId(String mascotaId) async {
    final response =
        await _supabase.from(tabla).select().eq('mascota_id', mascotaId);
    return _mapFilas(response);
  }

  @override
  Future<void> update(Turno turno) async {
    await _validarSolapamiento(turno);
    await _supabase.from(tabla).update(_mapTurno(turno)).eq('id', turno.id);
  }

  Future<void> _validarSolapamiento(Turno turno) async {
    final existentes = await getTurnosByVeterinario(turno.veterinarioId);
    final activos = existentes
        .where((t) => t.id != turno.id && t.estado != TurnoEstado.cancelado)
        .toList();
    if (_validateOverlap(turno, activos)) {
      throw TurnoOverlapException(
        'El turno se solapa con otro turno activo del veterinario ${turno.veterinarioId}',
      );
    }
  }

  Future<List<Turno>> _getTodos() async {
    final response = await _supabase.from(tabla).select();
    return _mapFilas(response);
  }

  List<Turno> _mapFilas(dynamic response) => (response as List)
      .map((row) => _mapRow(row as Map<String, dynamic>))
      .toList();

  Map<String, dynamic> _mapTurno(Turno turno) => {
        'id': turno.id,
        'mascota_id': turno.mascotaId,
        'veterinario_id': turno.veterinarioId,
        'fecha_hora_inicio': turno.fechaHoraInicio.toIso8601String(),
        'fecha_hora_fin': turno.fechaHoraFin.toIso8601String(),
        'estado': turno.estado.name,
        'motivo': turno.motivo,
        'observaciones': turno.observaciones,
        'fecha_alta': turno.fechaAlta.toIso8601String(),
        'fecha_ultima_modificacion':
            turno.fechaUltimaModificacion?.toIso8601String(),
      };

  Turno _mapRow(Map<String, dynamic> row) => Turno(
        id: row['id'] as String,
        mascotaId: row['mascota_id'] as String? ?? '',
        veterinarioId: row['veterinario_id'] as String? ?? '',
        fechaHoraInicio: DateTime.parse(row['fecha_hora_inicio'] as String),
        fechaHoraFin: DateTime.parse(row['fecha_hora_fin'] as String),
        estado: TurnoEstado.values.firstWhere(
          (e) => e.name == row['estado'],
          orElse: () => TurnoEstado.pendiente,
        ),
        motivo: row['motivo'] as String? ?? '',
        observaciones: row['observaciones'] as String?,
        fechaAlta: _fecha(row['fecha_alta']) ?? DateTime.now(),
        fechaUltimaModificacion: _fecha(row['fecha_ultima_modificacion']),
      );

  DateTime? _fecha(dynamic valor) =>
      valor == null ? null : DateTime.parse(valor as String);
}
