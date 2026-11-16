import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';

class DarDeBajaUsuarioUseCase {
  final IUsuariosRepository _repository;

  const DarDeBajaUsuarioUseCase(this._repository);

  Future<void> call({
    required String id,
    required String usuarioActualId,
  }) async {
    if (id == usuarioActualId) {
      throw const AutobajaException();
    }

    final usuario = await _repository.getById(id);
    if (usuario == null) {
      throw const UsuarioValidationException('Usuario no encontrado');
    }
    if (!usuario.activo) return;

    if (usuario.rol == RolUsuario.administrador) {
      final adminsActivos =
          await _repository.contarActivosPorRol(RolUsuario.administrador);
      if (adminsActivos <= 1) {
        throw const UltimoAdministradorException();
      }
    }

    await _repository.darDeBaja(id);
  }
}
