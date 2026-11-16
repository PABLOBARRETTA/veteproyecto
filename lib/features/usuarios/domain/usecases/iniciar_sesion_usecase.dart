import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';
import 'package:veteproyecto/features/usuarios/domain/services/password_hasher.dart';

/// Autentica a un usuario con email y contraseña (REQ-060/REQ-084).
///
/// La contraseña se verifica contra el hash persistido; nunca se compara en
/// texto plano. Un usuario dado de baja no puede iniciar sesión.
class IniciarSesionUseCase {
  final IUsuariosRepository _repository;
  final PasswordHasher _hasher;

  const IniciarSesionUseCase(this._repository, this._hasher);

  Future<Usuario> call({
    required String email,
    required String password,
  }) async {
    final emailNormalizado = email.trim().toLowerCase();
    final usuario = await _repository.getByEmail(emailNormalizado);

    if (usuario == null) {
      throw const CredencialesInvalidasException();
    }

    final credencialesValidas = _hasher.verificar(
      password,
      usuario.salt,
      usuario.passwordHash,
    );

    if (!credencialesValidas) {
      throw const CredencialesInvalidasException();
    }

    if (!usuario.activo) {
      throw const UsuarioInactivoException();
    }

    return usuario;
  }
}
