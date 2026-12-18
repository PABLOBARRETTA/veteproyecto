import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

/// Contrato de autenticación contra Supabase Auth.
///
/// El login real lo resuelve Supabase (`signInWithPassword`); el perfil con su
/// rol se carga desde `public.usuarios` usando el id de `auth.currentUser`.
abstract interface class IAuthRepository {
  /// Autentica con email y contraseña y devuelve el [Usuario] con su rol real.
  Future<Usuario> iniciarSesion({
    required String email,
    required String password,
  });

  /// Devuelve el usuario del `auth.currentUser` actual, o `null` si no hay
  /// sesión de Supabase activa. Se usa para revalidar la sesión.
  Future<Usuario?> usuarioActual();

  /// Cierra la sesión de Supabase Auth.
  Future<void> cerrarSesion();

  /// Envía un email con el enlace para restablecer la contraseña de [email].
  ///
  /// Por seguridad el envío no revela si el email existe: la operación se
  /// considera exitosa aunque la cuenta no esté registrada.
  Future<void> solicitarRecuperacionPassword({required String email});

  /// Fija una nueva contraseña para la sesión de recuperación activa
  /// (`supabase.auth.updateUser`). Requiere haber abierto el enlace del email.
  Future<void> restablecerPassword(String nuevaPassword);
}
