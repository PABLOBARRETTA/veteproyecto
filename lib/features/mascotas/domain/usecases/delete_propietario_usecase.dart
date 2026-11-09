import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';

class DeletePropietarioUseCase {
  final IPropietariosRepository _repository;

  DeletePropietarioUseCase(this._repository);

  Future<bool> call(String id) => _repository.delete(id);
}