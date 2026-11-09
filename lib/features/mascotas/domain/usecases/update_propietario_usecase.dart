import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/propietario_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/propietario_validator.dart';

/// Actualiza un propietario existente respetando las reglas de inmutabilidad
/// de `id`, `fechaAlta` y `estado` (REQ-002).
///
/// La baja y la reactivación se gestionan con sus propios use cases.
/// Lanza [PropietarioValidationException] si la entidad no es válida o si se
/// intenta modificar un campo inmutable.
class UpdatePropietarioUseCase {
  final IPropietariosRepository _repository;

  const UpdatePropietarioUseCase(this._repository);

  Future<Propietario> call(Propietario propietario) async {
    if (propietario.id.trim().isEmpty) {
      throw PropietarioValidationException(
        'El id del propietario es obligatorio',
        field: 'id',
      );
    }

    PropietarioValidator.validate(propietario);

    final existing = await _repository.getById(propietario.id);
    if (existing == null) {
      throw PropietarioValidationException(
        'Propietario no encontrado',
        field: 'id',
      );
    }

    if (existing.fechaAlta != propietario.fechaAlta) {
      throw PropietarioValidationException(
        'La fecha de alta no puede modificarse',
        field: 'fechaAlta',
      );
    }

    if (existing.estado != propietario.estado) {
      throw PropietarioValidationException(
        'El estado no puede modificarse desde la edición',
        field: 'estado',
      );
    }

    return _repository.update(propietario);
  }
}
