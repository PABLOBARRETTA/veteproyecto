import '../../data/models/turno_collection.dart';
import '../../domain/entities/turno.dart';
import '../../domain/entities/turno_estado.dart';
import '../../domain/exceptions/turno_exceptions.dart';
import '../../domain/repositories/i_turnos_repository.dart';
import '../../domain/usecases/validate_turno_overlap_usecase.dart';
import '../persistence/turnos_dao.dart';

/// Implementación de [ITurnosRepository] que delega en [TurnosDao] y mapea
/// entity↔collection, aplicando la verificación defensiva de solapamiento
/// (04-design.md §8.5, proposal §4.3) antes de `create`/`update`.
class TurnosRepositoryImpl implements ITurnosRepository {
  final TurnosDao _dao;
  final ValidateTurnoOverlapUseCase _validateOverlap;

  TurnosRepositoryImpl(this._dao, this._validateOverlap);

  @override
  Future<void> create(Turno turno) async {
    final existentes = _existentesActivosDe(turno.veterinarioId, excluirId: turno.id);
    if (_validateOverlap(turno, existentes)) {
      throw TurnoOverlapException(
        'El turno se solapa con otro turno activo del veterinario ${turno.veterinarioId}',
      );
    }
    await _dao.create(TurnoCollection.fromEntity(turno));
  }

  @override
  Future<Turno?> getById(String id) async {
    final collection = _dao.getById(id);
    return collection?.toEntity();
  }

  @override
  Future<List<Turno>> getTurnosByRangoFecha(DateTime inicio, DateTime fin) async {
    return _dao.getByRangoFecha(inicio, fin).map((c) => c.toEntity()).toList();
  }

  @override
  Future<List<Turno>> getTurnosByVeterinario(String veterinarioId) async {
    return _dao.getByVeterinario(veterinarioId).map((c) => c.toEntity()).toList();
  }

  @override
  Future<List<Turno>> getTurnosByMascotaId(String mascotaId) async {
    return _dao.getByMascotaId(mascotaId).map((c) => c.toEntity()).toList();
  }

  @override
  Future<void> update(Turno turno) async {
    final existentes = _existentesActivosDe(turno.veterinarioId, excluirId: turno.id);
    if (_validateOverlap(turno, existentes)) {
      throw TurnoOverlapException(
        'El turno se solapa con otro turno activo del veterinario ${turno.veterinarioId}',
      );
    }
    await _dao.update(TurnoCollection.fromEntity(turno));
  }

  /// Turnos activos (no Cancelado) de [veterinarioId], excluyendo [excluirId]
  /// (el propio turno en un update/reschedule no debe compararse consigo mismo).
  List<Turno> _existentesActivosDe(String veterinarioId, {required String excluirId}) {
    return _dao
        .getByVeterinario(veterinarioId)
        .map((c) => c.toEntity())
        .where((t) => t.id != excluirId && t.estado != TurnoEstado.cancelado)
        .toList();
  }
}
