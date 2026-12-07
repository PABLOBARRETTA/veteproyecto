import '../entities/lista_espera_entry.dart';

/// Contrato de repositorio para operaciones sobre [ListaEsperaEntry]
/// (04-design.md §7.3). Delega la persistencia real a [ListaEsperaDao],
/// esta interfaz vive en la capa de dominio.
abstract class IListaEsperaRepository {
  Future<void> create(ListaEsperaEntry entry);
  Future<ListaEsperaEntry?> getById(String id);

  /// Actualiza una entrada existente (mismo [ListaEsperaEntry.id]).
  /// Lanza `ListaEsperaEntryNotFoundException` si el id no existe.
  Future<void> update(ListaEsperaEntry entry);

  /// Candidatos en estado `esperando`, orden FIFO por fechaSolicitud ASC.
  /// Si [veterinarioId] se pasa, prioriza entries con ese veterinarioId o
  /// veterinarioId == null (sin preferencia); si es null, devuelve todos los
  /// que esperan sin filtrar por veterinario.
  Future<List<ListaEsperaEntry>> getCandidatos({String? veterinarioId});

  Future<void> marcarPromovida(String id);
  Future<void> cancelar(String id);
}
