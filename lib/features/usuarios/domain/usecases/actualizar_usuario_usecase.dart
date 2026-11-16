import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';
import 'package:veteproyecto/features/usuarios/domain/services/password_hasher.dart';

class ActualizarUsuarioUseCase {
  static const int passwordMinLength = 8;

  static final RegExp _emailPattern =
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final IUsuariosRepository _repository;
  final PasswordHasher _hasher;

  const ActualizarUsuarioUseCase(this._repository, this._hasher);

  Future<Usuario> call({
    required String id,
    String? nombre,
    String? email,
    RolUsuario? rol,
    bool? activo,
    String? nuevaPassword,
  }) async {
    final actual = await _repository.getById(id);
    if (actual == null) {
      throw const UsuarioValidationException('Usuario no encontrado');
    }

    var nombreNormalizado = actual.nombre;
    if (nombre != null) {
      nombreNormalizado = nombre.trim();
      if (nombreNormalizado.isEmpty) {
        throw const UsuarioValidationException(
          'El nombre es obligatorio',
          field: 'nombre',
        );
      }
    }

    var emailNormalizado = actual.email;
    if (email != null) {
      emailNormalizado = email.trim().toLowerCase();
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
      if (emailNormalizado != actual.email.trim().toLowerCase()) {
        final existente = await _repository.getByEmail(emailNormalizado);
        if (existente != null && existente.id != id) {
          throw const EmailDuplicadoException();
        }
      }
    }

    final nuevoRol = rol ?? actual.rol;
    final nuevoActivo = activo ?? actual.activo;

    final pierdeRolAdmin =
        actual.activo && actual.rol == RolUsuario.administrador &&
            (nuevoRol != RolUsuario.administrador || !nuevoActivo);
    if (pierdeRolAdmin) {
      final adminsActivos =
          await _repository.contarActivosPorRol(RolUsuario.administrador);
      if (adminsActivos <= 1) {
        throw const UltimoAdministradorException();
      }
    }

    String salt = actual.salt;
    String passwordHash = actual.passwordHash;
    if (nuevaPassword != null) {
      if (nuevaPassword.length < passwordMinLength) {
        throw const UsuarioValidationException(
          'La contrase��a debe tener al menos 8 caracteres',
          field: 'password',
        );
      }
      salt = _hasher.generarSalt();
      passwordHash = _hasher.hashear(nuevaPassword, salt);
    }

    final actualizado = actual.copyWith(
      nombre: nombreNormalizado,
      email: emailNormalizado,
      rol: nuevoRol,
      activo: nuevoActivo,
      salt: salt,
      passwordHash: passwordHash,
      fechaBaja: nuevoActivo ? actual.fechaBaja : DateTime.now(),
    );

    await _repository.save(actualizado);
    return actualizado;
  }
}
