import '../../data/models/lista_espera_entry_collection.dart';
import '../../domain/entities/lista_espera_entry.dart';
import '../../domain/repositories/i_lista_espera_repository.dart';
import '../persistence/lista_espera_dao.dart';

/// Implementación de [IListaEsperaRepository] que delega en [ListaEsperaDao]
/// y mapea entity↔collection (mismo patrón que [VeterinariosRepositoryImpl]).
class ListaEsperaRepositoryImpl implements IListaEsperaRepository {
  final ListaEsperaDao _dao;

  ListaEsperaRepositoryImpl(this._dao);

  @override
  Future<void> create(ListaEsperaEntry entry) async {
    final collection = ListaEsperaEntryCollection.fromEntity(entry);
    await _dao.create(collection);
  }

  @override
  Future<ListaEsperaEntry?> getById(String id) async {
    final collection = _dao.getById(id);
    return collection?.toEntity();
  }

  @override
  Future<void> update(ListaEsperaEntry entry) async {
    await _dao.update(ListaEsperaEntryCollection.fromEntity(entry));
  }

  @override
  Future<List<ListaEsperaEntry>> getCandidatos({String? veterinarioId}) async {
    final collections = _dao.getCandidatos(veterinarioId: veterinarioId);
    return collections.map((c) => c.toEntity()).toList();
  }

  @override
  Future<void> marcarPromovida(String id) async {
    await _dao.marcarPromovida(id);
  }

  @override
  Future<void> cancelar(String id) async {
    await _dao.cancelar(id);
  }
}
