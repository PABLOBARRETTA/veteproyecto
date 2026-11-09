import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';

class GetPropietariosUseCase {
  final IPropietariosRepository _repository;

  GetPropietariosUseCase(this._repository);

  Future<List<Propietario>> call() => _repository.getAll();
}