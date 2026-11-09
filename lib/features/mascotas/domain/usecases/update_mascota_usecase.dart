import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/mascota_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/mascota_validator.dart';

/// Actualiza una mascota existente respetando las reglas de inmutabilidad
/// de `id`, `propietarioId` y `fechaAlta` (REQ-004).
///
/// Lanza [MascotaValidationException] si la entidad no es válida o si se
/// intenta modificar un campo inmutable.
class UpdateMascotaUseCase {
  final IMascotasRepository _repository;
  final IPropietariosRepository _propietariosRepository;

  const UpdateMascotaUseCase(this._repository, this._propietariosRepository);

  Future<Mascota> call(Mascota mascota) async {
    if (mascota.id.trim().isEmpty) {
      throw MascotaValidationException(
        'El id de la mascota es obligatorio',
        field: 'id',
      );
    }

    MascotaValidator.validate(mascota);

    final existing = await _repository.getById(mascota.id);
    if (existing == null) {
      throw MascotaValidationException(
        'Mascota no encontrada',
        field: 'id',
      );
    }

    if (existing.propietarioId != mascota.propietarioId) {
      throw MascotaValidationException(
        'El propietario no puede modificarse después de la creación',
        field: 'propietarioId',
      );
    }

    if (existing.fechaAlta != mascota.fechaAlta) {
      throw MascotaValidationException(
        'La fecha de alta no puede modificarse',
        field: 'fechaAlta',
      );
    }

    final propietario =
        await _propietariosRepository.getById(mascota.propietarioId);
    MascotaValidator.validatePropietario(propietario);

    return _repository.update(mascota);
  }
}
