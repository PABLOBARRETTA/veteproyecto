import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';
import 'package:veteproyecto/features/usuarios/infrastructure/datasources/auth_supabase_datasource.dart';

/// Bootstrap del primer administrador: crea credencial en Supabase Auth
/// y el perfil en `public.usuarios`.
class BootstrapAdminUseCase {
  static const int passwordMinLength = 8;
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final IUsuariosRepository _repository;
  final AuthSupabaseDataSource _auth;

  const BootstrapAdminUseCase(this._repository, this._auth);

  Future<Usuario> call({
    required String nombre,
    required String email,
    required String password,
  }) async {
    if (await _repository.hayUsuarios()) {
      throw const UsuarioValidationException(
        'La configuración inicial ya fue completada',
        field: 'bootstrap',
      );
    }

    final nombreNormalizado = nombre.trim();
    if (nombreNormalizado.isEmpty) {
      throw const UsuarioValidationException('El nombre es obligatorio', field: 'nombre');
    }

    final emailNormalizado = email.trim().toLowerCase();
    if (emailNormalizado.isEmpty) {
      throw const UsuarioValidationException('El email es obligatorio', field: 'email');
    }
    if (!_emailPattern.hasMatch(emailNormalizado)) {
      throw const UsuarioValidationException('El email no es válido', field: 'email');
    }

    if (password.length < passwordMinLength) {
      throw const UsuarioValidationException(
        'La contraseña debe tener al menos 8 caracteres',
        field: 'password',
      );
    }

    final authId = await _auth.registrarBootstrap(
      email: emailNormalizado,
      password: password,
    );

    final now = DateTime.now();
    final usuario = Usuario(
      id: authId,
      nombre: nombreNormalizado,
      email: emailNormalizado,
      rol: RolUsuario.administrador,
      activo: true,
      fechaAlta: now,
    );

    await _auth.client.from('usuarios').insert({
      'id': authId,
      'nombre': nombreNormalizado,
      'email': emailNormalizado,
      'rol': 'admin',
      'activo': true,
      'fecha_alta': now.toIso8601String(),
      'fecha_baja': null,
    });

    return usuario;
  }
}
