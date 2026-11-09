import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/mascota_validator.dart';

/// Crea una mascota aplicando las validaciones de negocio (REQ-013 a REQ-016).
///
/// Lanza [MascotaValidationException] si la entidad no es válida o si el
/// propietario no existe / está inactivo.
class CreateMascotaUseCase {
  final IMascotasRepository _repository;
  final IPropietariosRepository _propietariosRepository;

  const CreateMascotaUseCase(this._repository, this._propietariosRepository);

  Future<Mascota> call(Mascota mascota) async {
    MascotaValidator.validate(mascota);

    final propietario =
        await _propietariosRepository.getById(mascota.propietarioId);
    MascotaValidator.validatePropietario(propietario);

    return _repository.create(mascota);
  }
}
