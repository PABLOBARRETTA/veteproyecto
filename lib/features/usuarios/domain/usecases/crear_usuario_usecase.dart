import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';

class CrearUsuarioUseCase {
  static const int passwordMinLength = 8;
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final IUsuariosRepository _repository;

  const CrearUsuarioUseCase(this._repository);

  Future<Usuario> call({
    required String nombre,
    required String email,
    required String password,
    required RolUsuario rol,
  }) async {
    final nombreNormalizado = nombre.trim();
    if (nombreNormalizado.isEmpty) {
      throw const UsuarioValidationException('El nombre es obligatorio', field: 'nombre');
    }

    final emailNormalizado = email.trim().toLowerCase();
    if (emailNormalizado.isEmpty) {
      throw const UsuarioValidationException('El email es obligatorio', field: 'email');
    }
    if (!_emailPattern.hasMatch(emailNormalizado)) {
      throw const UsuarioValidationException('El email no es válido', field: 'email');
    }

    if (password.length < passwordMinLength) {
      throw const UsuarioValidationException(
        'La contraseña debe tener al menos 8 caracteres',
        field: 'password',
      );
    }

    final usuario = await _repository.crear(
      nombre: nombreNormalizado,
      email: emailNormalizado,
      password: password,
      rol: rol,
    );

    if (rol == RolUsuario.veterinario) {
      await _repository.aprovisionarPerfilVeterinario(
        usuarioId: usuario.id,
        nombre: usuario.nombre,
        email: usuario.email,
        activo: usuario.activo,
      );
    }

    return usuario;
  }
}
