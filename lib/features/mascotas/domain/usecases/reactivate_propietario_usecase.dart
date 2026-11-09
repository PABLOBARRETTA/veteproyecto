import 'package:veteproyecto/features/mascotas/domain/exceptions/propietario_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';

/// Reactiva un propietario dado de baja (REQ-004).
class ReactivatePropietarioUseCase {
  final IPropietariosRepository _repository;

  const ReactivatePropietarioUseCase(this._repository);

  Future<bool> call(String id) async {
    if (id.trim().isEmpty) {
      throw PropietarioValidationException(
        'El id del propietario es obligatorio',
        field: 'id',
      );
    }
    return _repository.reactivate(id);
  }
}
