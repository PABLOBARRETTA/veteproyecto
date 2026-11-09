import '../entities/lista_espera_entry.dart';
import '../repositories/i_lista_espera_repository.dart';

/// Consulta candidatas promovibles de la lista de espera, filtrando por
/// veterinario cuando corresponde (matching inclusivo, ver repo). REQ-006.
class GetPromotableListaEsperaEntriesUseCase {
  final IListaEsperaRepository _listaEsperaRepository;
  const GetPromotableListaEsperaEntriesUseCase(this._listaEsperaRepository);

  Future<List<ListaEsperaEntry>> call({String? veterinarioId}) {
    return _listaEsperaRepository.getCandidatos(veterinarioId: veterinarioId);
  }
}
