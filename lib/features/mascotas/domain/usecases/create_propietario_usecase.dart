import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';

class CreatePropietarioUseCase {
  final IPropietariosRepository _repository;

  CreatePropietarioUseCase(this._repository);

  Future<Propietario> call(Propietario propietario) => _repository.create(propietario);
}