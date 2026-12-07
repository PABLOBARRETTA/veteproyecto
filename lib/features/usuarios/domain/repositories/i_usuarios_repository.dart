import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

/// Contrato de persistencia de usuarios (perfiles en `public.usuarios`).
abstract interface class IUsuariosRepository {
  Future<bool> hayUsuarios();

  Future<List<Usuario>> getAll();
  Future<Usuario?> getById(String id);
  Future<Usuario?> getByEmail(String emailNormalizado);

  /// Crea credenciales en Supabase Auth + perfil en public.usuarios.
  /// Devuelve el usuario creado (con id real de Auth).
  Future<Usuario> crear({
    required String nombre,
    required String email,
    required String password,
    required RolUsuario rol,
  });

  /// Actualiza el perfil. Si [nuevaPassword] no es null, intenta resetearla.
  Future<Usuario> actualizar({
    required String id,
    required String nombre,
    required String email,
    required RolUsuario rol,
    required bool activo,
    DateTime? fechaBaja,
    String? nuevaPassword,
  });

  Future<void> darDeBaja(String id);
  Future<int> contarActivosPorRol(RolUsuario rol);
}
