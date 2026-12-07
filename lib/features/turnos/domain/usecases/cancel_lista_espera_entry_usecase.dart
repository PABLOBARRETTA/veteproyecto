import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';

/// Caso de uso para cancelar una entrada en lista de espera (REQ-005),
/// por ejemplo cuando el cliente ya no necesita el turno.
///
/// Lanza `ListaEsperaEntryNotFoundException` (desde el repositorio) si el id
/// no existe.
class CancelListaEsperaEntryUseCase {
  final IListaEsperaRepository _listaEsperaRepository;

  const CancelListaEsperaEntryUseCase(this._listaEsperaRepository);

  Future<void> call(String listaEsperaEntryId) {
    return _listaEsperaRepository.cancelar(listaEsperaEntryId);
  }
}