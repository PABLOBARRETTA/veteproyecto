import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';

class GetMascotasUseCase {
  final IMascotasRepository _repository;

  GetMascotasUseCase(this._repository);

  Future<List<Mascota>> call() => _repository.getAll();
}