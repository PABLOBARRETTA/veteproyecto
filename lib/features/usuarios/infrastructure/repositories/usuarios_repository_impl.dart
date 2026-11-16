import 'package:veteproyecto/features/usuarios/data/models/usuario_collection.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';
import 'package:veteproyecto/features/usuarios/infrastructure/persistence/usuarios_dao.dart';

/// Implementación de [IUsuariosRepository] que delega en [UsuariosDao] y
/// mapea entidad ↔ colección.
class UsuariosRepositoryImpl implements IUsuariosRepository {
  final UsuariosDao _dao;

  UsuariosRepositoryImpl(this._dao);

  @override
  bool get hayUsuarios => _dao.hayUsuarios;

  @override
  Future<List<Usuario>> getAll() async {
    return _dao.getAll().map((collection) => collection.toEntity()).toList();
  }

  @override
  Future<Usuario?> getById(String id) async {
    return _dao.getById(id)?.toEntity();
  }

  @override
  Future<Usuario?> getByEmail(String emailNormalizado) async {
    return _dao.getByEmail(emailNormalizado)?.toEntity();
  }

  @override
  Future<void> save(Usuario usuario) async {
    await _dao.save(UsuarioCollection.fromEntity(usuario));
  }

  @override
  Future<void> darDeBaja(String id) async {
    await _dao.darDeBaja(id);
  }

  @override
  Future<int> contarActivosPorRol(RolUsuario rol) async {
    return _dao.contarActivosPorRol(rol);
  }
}
