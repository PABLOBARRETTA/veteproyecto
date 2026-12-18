import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_auth_repository.dart';
import 'package:veteproyecto/features/usuarios/infrastructure/datasources/auth_supabase_datasource.dart';

/// Implementación de [IAuthRepository] sobre Supabase Auth.
///
/// Traduce los fallos de Supabase Auth a las excepciones de negocio del módulo
/// y valida que el perfil exista y esté activo antes de abrir la sesión.
class AuthRepositoryImpl implements IAuthRepository {
  final AuthSupabaseDataSource _datasource;

  AuthRepositoryImpl(this._datasource);

  @override
  Future<Usuario> iniciarSesion({
    required String email,
    required String password,
  }) async {
    late final User user;
    try {
      user = await _datasource.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException {
      throw const CredencialesInvalidasException();
    }

    final usuario = await _datasource.fetchUsuarioById(user.id);
    if (usuario == null) {
      await _datasource.signOut();
      throw const UsuarioValidationException(
        'No se encontró el perfil del usuario autenticado',
        field: 'perfil',
      );
    }
    if (!usuario.activo) {
      await _datasource.signOut();
      throw const UsuarioInactivoException();
    }
    return usuario;
  }

  @override
  Future<Usuario?> usuarioActual() async {
    final id = _datasource.currentUserId;
    if (id == null) return null;
    return _datasource.fetchUsuarioById(id);
  }

  @override
  Future<void> cerrarSesion() => _datasource.signOut();

  @override
  Future<void> solicitarRecuperacionPassword({required String email}) async {
    try {
      await _datasource.enviarEmailRecuperacion(email.trim().toLowerCase());
    } on AuthException {
      throw const RecuperacionPasswordException();
    }
  }

  @override
  Future<void> restablecerPassword(String nuevaPassword) async {
    try {
      await _datasource.actualizarPassword(nuevaPassword);
    } on AuthException {
      throw const RestablecerPasswordException();
    }
  }
}
