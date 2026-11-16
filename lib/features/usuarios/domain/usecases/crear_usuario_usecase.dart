import 'package:uuid/uuid.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';
import 'package:veteproyecto/features/usuarios/domain/services/password_hasher.dart';

class CrearUsuarioUseCase {
  static const int passwordMinLength = 8;

  static final RegExp _emailPattern =
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final IUsuariosRepository _repository;
  final PasswordHasher _hasher;

  const CrearUsuarioUseCase(this._repository, this._hasher);

  Future<Usuario> call({
    required String nombre,
    required String email,
    required String password,
    required RolUsuario rol,
  }) async {
    final nombreNormalizado = nombre.trim();
    if (nombreNormalizado.isEmpty) {
      throw const UsuarioValidationException(
        'El nombre es obligatorio',
        field: 'nombre',
      );
    }

    final emailNormalizado = email.trim().toLowerCase();
    if (emailNormalizado.isEmpty) {
      throw const UsuarioValidationException(
        'El email es obligatorio',
        field: 'email',
      );
    }
    if (!_emailPattern.hasMatch(emailNormalizado)) {
      throw const UsuarioValidationException(
        'El email no es vǭlido',
        field: 'email',
      );
    }

    if (password.length < passwordMinLength) {
      throw const UsuarioValidationException(
        'La contrase��a debe tener al menos 8 caracteres',
        field: 'password',
      );
    }

    final existente = await _repository.getByEmail(emailNormalizado);
    if (existente != null) {
      throw const EmailDuplicadoException();
    }

    final salt = _hasher.generarSalt();
    final usuario = Usuario(
      id: const Uuid().v4(),
      nombre: nombreNormalizado,
      email: emailNormalizado,
      rol: rol,
      salt: salt,
      passwordHash: _hasher.hashear(password, salt),
      fechaAlta: DateTime.now(),
    );

    await _repository.save(usuario);
    return usuario;
  }
}
