import 'package:hive/hive.dart';
import 'package:veteproyecto/features/usuarios/data/models/usuario_collection.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';

/// DAO de usuarios sobre una caja tipada `Box<UsuarioCollection>`
/// (typeId 7, caja `usuarios`).
///
/// La caja se abre durante el bootstrap (`openHiveDatabase`), por lo que
/// [hayUsuarios] puede consultarse de forma síncrona para decidir el redirect
/// inicial (REQ-063).
class UsuariosDao {
  final Box<UsuarioCollection> _box;

  UsuariosDao(this._box);

  /// Indica si ya existe al menos un registro en la caja.
  bool get hayUsuarios => _box.isNotEmpty;

  /// Devuelve todos los registros, activos e inactivos.
  List<UsuarioCollection> getAll() => _box.values.toList();

  /// Busca por id. Devuelve `null` si no existe.
  UsuarioCollection? getById(String id) => _box.get(id);

  /// Busca por email normalizando el valor consultado (REQ-081).
  UsuarioCollection? getByEmail(String email) {
    final target = _normalizarEmail(email);
    for (final usuario in _box.values) {
      if (_normalizarEmail(usuario.email) == target) return usuario;
    }
    return null;
  }

  /// Inserta o actualiza un usuario por su id.
  Future<void> save(UsuarioCollection usuario) async {
    await _box.put(usuario.id, usuario);
  }

  /// Baja lógica: `activo=false` y `fechaBaja=now` (REQ-084).
  ///
  /// No elimina el registro. Si el id no existe, no modifica la caja.
  Future<void> darDeBaja(String id) async {
    final actual = _box.get(id);
    if (actual == null) return;
    await _box.put(
      id,
      actual.copyWith(activo: false, fechaBaja: DateTime.now()),
    );
  }

  /// Cuenta los usuarios activos con el rol indicado.
  int contarActivosPorRol(RolUsuario rol) {
    return _box.values
        .where((usuario) => usuario.activo && usuario.rol == rol.name)
        .length;
  }

  static String _normalizarEmail(String email) => email.trim().toLowerCase();
}
