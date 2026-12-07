import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';

class DeactivateVeterinarioUseCase {
  final IVeterinariosRepository _repository;

  const DeactivateVeterinarioUseCase(this._repository);

  Future<void> call(String id) async {
    final veterinario = await _repository.getById(id);
    if (veterinario == null) throw VeterinarioNotFoundException(id);
    if (!veterinario.activo) return;

    await _repository.deactivate(id);
  }
}
