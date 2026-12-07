import 'package:hive/hive.dart';

import '../../data/models/lista_espera_entry_collection.dart';
import '../../domain/entities/lista_espera_estado.dart';
import '../../domain/exceptions/turno_exceptions.dart';

/// DAO for ListaEsperaEntry persistence using Hive.
///
/// Opera sobre una caja tipada `Box<ListaEsperaEntryCollection>` (typeId 6,
/// caja 'lista_espera' en producción, ver ADR-5 de 04-design.md), siguiendo
/// el mismo patrón de inyección de `Box` por constructor que `TurnosDao`.
class ListaEsperaDao {
  final Box<ListaEsperaEntryCollection> _box;

  ListaEsperaDao(this._box);

  /// Crea una nueva entrada en lista de espera.
  Future<void> create(ListaEsperaEntryCollection entry) async {
    await _box.put(entry.id, entry);
  }

  /// Obtiene una entrada por id. Devuelve null si no existe.
  ListaEsperaEntryCollection? getById(String id) {
    return _box.get(id);
  }

  /// Actualiza una entrada existente. Lanza
  /// `ListaEsperaEntryNotFoundException` si el id no existe.
  Future<void> update(ListaEsperaEntryCollection entry) async {
    if (!_box.containsKey(entry.id)) {
      throw ListaEsperaEntryNotFoundException(entry.id);
    }
    await _box.put(entry.id, entry);
  }

  /// Candidatos en estado `esperando`, orden FIFO por `fechaSolicitud` ASC
  /// (04-design.md §7.3). Si [veterinarioId] se pasa, incluye las entries
  /// con ese veterinarioId o `veterinarioId == null` (sin preferencia); si
  /// es null, devuelve todas las que esperan sin filtrar por veterinario.
  List<ListaEsperaEntryCollection> getCandidatos({String? veterinarioId}) {
    final candidatos = _box.values.where((e) {
      if (e.estado != ListaEsperaEstado.esperando.name) return false;
      if (veterinarioId == null) return true;
      return e.veterinarioId == veterinarioId || e.veterinarioId == null;
    }).toList();

    candidatos.sort((a, b) => a.fechaSolicitud.compareTo(b.fechaSolicitud));
    return candidatos;
  }

  /// Marca la entrada como promovida/consumida (REQ-007). Lanza
  /// `ListaEsperaEntryNotFoundException` si el id no existe.
  Future<void> marcarPromovida(String id) async {
    await _actualizarEstado(id, ListaEsperaEstado.promovida);
  }

  /// Marca la entrada como cancelada. Lanza
  /// `ListaEsperaEntryNotFoundException` si el id no existe.
  Future<void> cancelar(String id) async {
    await _actualizarEstado(id, ListaEsperaEstado.cancelada);
  }

  Future<void> _actualizarEstado(String id, ListaEsperaEstado nuevoEstado) async {
    final entry = _box.get(id);
    if (entry == null) throw ListaEsperaEntryNotFoundException(id);

    final actualizado = ListaEsperaEntryCollection(
      id: entry.id,
      mascotaId: entry.mascotaId,
      veterinarioId: entry.veterinarioId,
      motivo: entry.motivo,
      fechaSolicitud: entry.fechaSolicitud,
      estado: nuevoEstado.name,
      observaciones: entry.observaciones,
    );
    await _box.put(id, actualizado);
  }
}
