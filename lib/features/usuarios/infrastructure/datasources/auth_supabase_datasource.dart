import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

/// Datasource de autenticación/usuarios sobre Supabase.
///
/// - Login: `signInWithPassword` (Supabase Auth).
/// - Perfil: tabla `public.usuarios` (id = auth.users.id).
/// - Alta de usuarios: crea credenciales con un cliente secundario
///   (sin persistir sesión) para no pisar la sesión del admin logueado.
class AuthSupabaseDataSource {
  static const String tablaUsuarios = 'usuarios';

  /// URL de retorno del enlace de recuperación en plataformas nativas.
  ///
  /// En web se envía `null` y Supabase vuelve al origen actual (Site URL). En
  /// nativo se necesita un esquema propio registrado en la app y en la lista de
  /// redirect URLs permitidas del proyecto de Supabase.
  static const String redirectRecuperacion =
      'com.veteproyecto.app://reset-password';

  final SupabaseClient _supabase;
  final String _supabaseUrl;
  final String _supabaseAnonKey;

  AuthSupabaseDataSource({
    SupabaseClient? supabase,
    String supabaseUrl = '',
    String supabaseAnonKey = '',
  })  : _supabase = supabase ?? Supabase.instance.client,
        _supabaseUrl = supabaseUrl,
        _supabaseAnonKey = supabaseAnonKey;

  SupabaseClient get client => _supabase;

  Future<User> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final response = await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('No se pudo autenticar al usuario');
    }
    return user;
  }

  String? get currentUserId => _supabase.auth.currentUser?.id;

  Future<Map<String, dynamic>?> fetchUsuarioRow(String id) {
    return _supabase.from(tablaUsuarios).select().eq('id', id).maybeSingle();
  }

  Future<Usuario?> fetchUsuarioById(String id) async {
    final row = await fetchUsuarioRow(id);
    if (row == null) return null;
    return mapRow(row);
  }

  Future<void> signOut() => _supabase.auth.signOut();

  /// Crea credenciales en Supabase Auth sin alterar la sesión actual.
  /// Devuelve el id (UUID) del usuario creado en Auth.
  Future<String> crearCredenciales({
    required String email,
    required String password,
  }) async {
    final secondary = SupabaseClient(
      _supabaseUrl,
      _supabaseAnonKey,
      authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit),
    );
    try {
      final res = await secondary.auth.signUp(email: email, password: password);
      final user = res.user;
      if (user == null) {
        throw const AuthException('No se pudo crear el usuario en Auth');
      }
      return user.id;
    } finally {
      await secondary.dispose();
    }
  }

  /// Registra credenciales durante bootstrap (no hay sesión admin que preservar).
  /// Devuelve el id del usuario creado y deja la sesión iniciada.
  Future<String> registrarBootstrap({
    required String email,
    required String password,
  }) async {
    final res = await _supabase.auth.signUp(email: email, password: password);
    final user = res.user;
    if (user == null) {
      throw const AuthException('No se pudo crear el usuario en Auth');
    }
    return user.id;
  }

  /// Actualiza contraseña del usuario actualmente autenticado.
  Future<void> actualizarPassword(String password) async {
    await _supabase.auth.updateUser(UserAttributes(password: password));
  }

  /// Envía un email con el enlace para restablecer la contraseña.
  ///
  /// Al abrir el enlace, Supabase crea una sesión de recuperación y emite el
  /// evento `passwordRecovery`; recién ahí se puede llamar a
  /// [actualizarPassword] para fijar la nueva contraseña.
  Future<void> enviarEmailRecuperacion(String email) {
    return _supabase.auth.resetPasswordForEmail(
      email,
      redirectTo: kIsWeb ? null : redirectRecuperacion,
    );
  }

  Usuario mapRow(Map<String, dynamic> row) {
    final email = (row['email'] as String?)?.trim().toLowerCase() ?? '';
    final nombre = (row['nombre'] as String?)?.trim();
    return Usuario(
      id: row['id'] as String,
      nombre: (nombre == null || nombre.isEmpty) ? email : nombre,
      email: email,
      rol: parseRol(row['rol'] as String?),
      activo: row['activo'] as bool? ?? true,
      fechaAlta: parseFecha(row['fecha_alta']) ?? DateTime.now(),
      fechaBaja: parseFecha(row['fecha_baja']),
    );
  }

  static RolUsuario parseRol(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'admin':
      case 'administrador':
        return RolUsuario.administrador;
      case 'veterinario':
        return RolUsuario.veterinario;
      case 'recepcionista':
        return RolUsuario.recepcionista;
      default:
        return RolUsuario.recepcionista;
    }
  }

  static DateTime? parseFecha(dynamic valor) {
    if (valor == null) return null;
    if (valor is DateTime) return valor;
    return DateTime.tryParse(valor as String);
  }
}
