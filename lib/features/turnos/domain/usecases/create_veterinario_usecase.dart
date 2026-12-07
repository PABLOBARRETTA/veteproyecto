import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';

import 'veterinario_validator.dart';

class CreateVeterinarioUseCase {
  final IVeterinariosRepository _repository;

  const CreateVeterinarioUseCase(this._repository);

  Future<Veterinario> call({
    required String nombre,
    String? especialidad,
    String? matricula,
    String? telefono,
    String? email,
    String? usuarioId,
  }) async {
    final nombreValidado = VeterinarioValidator.validateNombre(nombre);
    VeterinarioValidator.validateEmail(email);

    final veterinario = Veterinario.create(
      nombre: nombreValidado,
      especialidad: VeterinarioValidator.normalizar(especialidad),
      matricula: VeterinarioValidator.normalizar(matricula),
      telefono: VeterinarioValidator.normalizar(telefono),
      email: VeterinarioValidator.normalizar(email),
      usuarioId: VeterinarioValidator.normalizar(usuarioId),
    );
    await _repository.create(veterinario);
    return veterinario;
  }
}
