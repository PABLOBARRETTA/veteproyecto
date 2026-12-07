import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';

import 'veterinario_validator.dart';

class UpdateVeterinarioUseCase {
  final IVeterinariosRepository _repository;

  const UpdateVeterinarioUseCase(this._repository);

  Future<Veterinario> call({
    required String id,
    required String nombre,
    String? especialidad,
    String? matricula,
    String? telefono,
    String? email,
    String? usuarioId,
  }) async {
    final existente = await _repository.getById(id);
    if (existente == null) throw VeterinarioNotFoundException(id);
    if (!existente.activo) throw VeterinarioInactivoException(id);

    final nombreValidado = VeterinarioValidator.validateNombre(nombre);
    VeterinarioValidator.validateEmail(email);

    final actualizado = Veterinario(
      id: existente.id,
      nombre: nombreValidado,
      especialidad: VeterinarioValidator.normalizar(especialidad),
      matricula: VeterinarioValidator.normalizar(matricula),
      telefono: VeterinarioValidator.normalizar(telefono),
      email: VeterinarioValidator.normalizar(email),
      usuarioId: VeterinarioValidator.normalizar(usuarioId),
      activo: existente.activo,
      fechaAlta: existente.fechaAlta,
      fechaBaja: existente.fechaBaja,
    );
    await _repository.update(actualizado);
    return actualizado;
  }
}
