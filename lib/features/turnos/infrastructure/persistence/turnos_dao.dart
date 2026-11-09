import 'package:hive/hive.dart';

import '../../data/models/turno_collection.dart';

/// DAO for Turnos persistence using Hive.
///
/// Opera sobre una caja tipada `Box<TurnoCollection>` (typeId 5, caja
/// 'turnos' en producción, ver ADR-3 de 04-design.md), a diferencia de
/// ConsultasDao que usa `Box<Map>` por deuda técnica heredada.
class TurnosDao {
  final Box<TurnoCollection> _box;

  TurnosDao(this._box);

  /// Crea un nuevo turno.
  Future<void> create(TurnoCollection turno) async {
    await _box.put(turno.id, turno);
  }

  /// Obtiene un turno por id. Devuelve null si no existe.
  TurnoCollection? getById(String id) {
    return _box.get(id);
  }

  /// Devuelve los turnos cuya franja horaria intersecta el rango
  /// `[inicio, fin)` consultado (REQ-008), usando la misma semántica
  /// estricta de intersección que ValidateTurnoOverlapUseCase (04-design.md §5):
  /// `turno.inicio < fin && inicio < turno.fin`. Turnos contiguos a los
  /// límites del rango (ej. un turno que empieza exactamente cuando el
  /// rango termina) NO se consideran intersección.
  List<TurnoCollection> getByRangoFecha(DateTime inicio, DateTime fin) {
    return _box.values
        .where(
          (t) => t.fechaHoraInicio.isBefore(fin) && inicio.isBefore(t.fechaHoraFin),
        )
        .toList();
  }

  /// Devuelve todos los turnos de un veterinario.
  List<TurnoCollection> getByVeterinario(String veterinarioId) {
    return _box.values.where((t) => t.veterinarioId == veterinarioId).toList();
  }

  /// Devuelve todos los turnos de una mascota.
  List<TurnoCollection> getByMascotaId(String mascotaId) {
    return _box.values.where((t) => t.mascotaId == mascotaId).toList();
  }

  /// Actualiza un turno existente.
  Future<void> update(TurnoCollection turno) async {
    await _box.put(turno.id, turno);
  }
}
