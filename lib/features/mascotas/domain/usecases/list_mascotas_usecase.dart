import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/mascotas_query.dart';

/// Lista mascotas aplicando búsqueda, filtros y paginación (REQ-007/008/010-012).
class ListMascotasUseCase {
  final IMascotasRepository _mascotasRepository;
  final IPropietariosRepository _propietariosRepository;

  const ListMascotasUseCase(
    this._mascotasRepository,
    this._propietariosRepository,
  );

  Future<PagedMascotas> call(MascotasQuery query) async {
    final mascotas = query.showInactive
        ? await _mascotasRepository.getAllIncludingInactive()
        : await _mascotasRepository.getAll();

    final propietarios = await _propietariosRepository.getAll();
    final propietariosById = <String, Propietario>{
      for (final propietario in propietarios) propietario.id: propietario,
    };

    return queryMascotas(
      mascotas: mascotas,
      query: query,
      propietariosById: propietariosById,
    );
  }
}
