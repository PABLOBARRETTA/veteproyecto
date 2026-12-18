import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';

class ActualizarUsuarioUseCase {
  static const int passwordMinLength = 8;
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final IUsuariosRepository _repository;

  const ActualizarUsuarioUseCase(this._repository);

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
        throw const UsuarioValidationException('El nombre es obligatorio', field: 'nombre');
      }
    }

    var emailNormalizado = actual.email;
    if (email != null) {
      emailNormalizado = email.trim().toLowerCase();
      if (emailNormalizado.isEmpty) {
        throw const UsuarioValidationException('El email es obligatorio', field: 'email');
      }
      if (!_emailPattern.hasMatch(emailNormalizado)) {
        throw const UsuarioValidationException('El email no es válido', field: 'email');
      }
    }

    final nuevoRol = rol ?? actual.rol;
    final nuevoActivo = activo ?? actual.activo;

    final pierdeRolAdmin = actual.activo &&
        actual.rol == RolUsuario.administrador &&
        (nuevoRol != RolUsuario.administrador || !nuevoActivo);
    if (pierdeRolAdmin) {
      final adminsActivos = await _repository.contarActivosPorRol(RolUsuario.administrador);
      if (adminsActivos <= 1) {
        throw const UltimoAdministradorException();
      }
    }

    if (nuevaPassword != null && nuevaPassword.isNotEmpty) {
      if (nuevaPassword.length < passwordMinLength) {
        throw const UsuarioValidationException(
          'La contraseña debe tener al menos 8 caracteres',
          field: 'password',
        );
      }
    }

    final actualizado = await _repository.actualizar(
      id: id,
      nombre: nombreNormalizado,
      email: emailNormalizado,
      rol: nuevoRol,
      activo: nuevoActivo,
      fechaBaja: nuevoActivo ? actual.fechaBaja : DateTime.now(),
      nuevaPassword: (nuevaPassword != null && nuevaPassword.isNotEmpty) ? nuevaPassword : null,
    );

    if (nuevoRol == RolUsuario.veterinario) {
      await _repository.aprovisionarPerfilVeterinario(
        usuarioId: actualizado.id,
        nombre: actualizado.nombre,
        email: actualizado.email,
        activo: actualizado.activo,
      );
    }

    return actualizado;
  }
}
