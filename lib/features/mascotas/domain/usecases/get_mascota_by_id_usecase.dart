import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/mascota_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';

/// Use case to retrieve a pet by its ID.
///
/// Returns [Mascota] if found, null otherwise.
class GetMascotaByIdUseCase {
  final IMascotasRepository _repository;

  const GetMascotaByIdUseCase(this._repository);

  /// Retrieves a pet by [id].
  ///
  /// Returns the [Mascota] if found, null if not found.
  /// Throws [MascotaValidationException] if [id] is empty.
  Future<Mascota?> call(String id) async {
    if (id.trim().isEmpty) {
      throw MascotaValidationException(
        'El id de la mascota es obligatorio',
        field: 'id',
      );
    }
    return _repository.getById(id);
  }
}
