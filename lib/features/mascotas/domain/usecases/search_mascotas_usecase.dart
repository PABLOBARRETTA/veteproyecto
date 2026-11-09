import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';

class SearchMascotasUseCase {
  final IMascotasRepository _repository;

  const SearchMascotasUseCase(this._repository);

  /// Busca mascotas por nombre (coincidencia parcial, case-insensitive).
  ///
  /// Normaliza la consulta eliminando espacios al inicio y al final.
  Future<List<Mascota>> call(String query) async {
    return _repository.searchByNombre(query.trim());
  }
}
