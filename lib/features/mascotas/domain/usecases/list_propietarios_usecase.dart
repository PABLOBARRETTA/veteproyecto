import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/propietarios_query.dart';

/// Lista propietarios aplicando búsqueda, filtro de inactivos y paginación
/// (REQ-005/006/007).
class ListPropietariosUseCase {
  final IPropietariosRepository _repository;

  const ListPropietariosUseCase(this._repository);

  Future<PagedPropietarios> call(PropietariosQuery query) async {
    final propietarios = query.showInactive
        ? await _repository.getAllIncludingInactive()
        : await _repository.getAll();

    return queryPropietarios(
      propietarios: propietarios,
      query: query,
    );
  }
}
