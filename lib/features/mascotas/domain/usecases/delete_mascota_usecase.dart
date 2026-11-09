import 'package:veteproyecto/features/mascotas/domain/exceptions/mascota_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';

class DeleteMascotaUseCase {
  final IMascotasRepository _repository;

  const DeleteMascotaUseCase(this._repository);

  Future<bool> call(String id) async {
    if (id.trim().isEmpty) {
      throw MascotaValidationException(
        'El id de la mascota es obligatorio',
        field: 'id',
      );
    }
    return _repository.delete(id);
  }
}
