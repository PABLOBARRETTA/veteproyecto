import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

/// Contrato de persistencia de usuarios.
abstract interface class IUsuariosRepository {
  /// Indica si ya existe al menos un usuario registrado (REQ-063).
  bool get hayUsuarios;

  Future<List<Usuario>> getAll();
  Future<Usuario?> getById(String id);
  Future<Usuario?> getByEmail(String emailNormalizado);
  Future<void> save(Usuario usuario);
  Future<void> darDeBaja(String id);
  Future<int> contarActivosPorRol(RolUsuario rol);
}
