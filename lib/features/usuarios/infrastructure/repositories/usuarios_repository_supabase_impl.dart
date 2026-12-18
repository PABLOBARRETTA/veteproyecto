import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';
import 'package:veteproyecto/features/usuarios/infrastructure/datasources/auth_supabase_datasource.dart';

/// Repositorio de usuarios sobre Supabase (`public.usuarios` + Supabase Auth).
class UsuariosRepositorySupabaseImpl implements IUsuariosRepository {
  static const String tabla = 'usuarios';
  static const String tablaVeterinarios = 'veterinarios';

  final SupabaseClient _supabase;
  final AuthSupabaseDataSource _auth;

  UsuariosRepositorySupabaseImpl({
    SupabaseClient? supabase,
    AuthSupabaseDataSource? auth,
  })  : _supabase = supabase ?? Supabase.instance.client,
        _auth = auth ??
            AuthSupabaseDataSource(supabase: supabase ?? Supabase.instance.client);

  @override
  Future<bool> hayUsuarios() async {
    final res = await _supabase.rpc('hay_usuarios');
    return res == true;
  }

  @override
  Future<List<Usuario>> getAll() async {
    final filas = await _supabase.from(tabla).select().order('nombre');
    return (filas as List)
        .map((f) => _auth.mapRow(f as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Usuario?> getById(String id) async {
    final fila = await _supabase.from(tabla).select().eq('id', id).maybeSingle();
    return fila == null ? null : _auth.mapRow(fila);
  }

  @override
  Future<Usuario?> getByEmail(String emailNormalizado) async {
    final email = emailNormalizado.trim().toLowerCase();
    final fila =
        await _supabase.from(tabla).select().eq('email', email).maybeSingle();
    return fila == null ? null : _auth.mapRow(fila);
  }

  @override
  Future<Usuario> crear({
    required String nombre,
    required String email,
    required String password,
    required RolUsuario rol,
  }) async {
    final emailNormalizado = email.trim().toLowerCase();
    final existente = await getByEmail(emailNormalizado);
    if (existente != null) {
      throw const EmailDuplicadoException();
    }

    late final String authId;
    try {
      authId = await _auth.crearCredenciales(
        email: emailNormalizado,
        password: password,
      );
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('already') ||
          msg.contains('registered') ||
          msg.contains('exists')) {
        throw const EmailDuplicadoException();
      }
      rethrow;
    }

    final now = DateTime.now();
    final payload = {
      'id': authId,
      'nombre': nombre.trim(),
      'email': emailNormalizado,
      'rol': _rolToDb(rol),
      'activo': true,
      'fecha_alta': now.toIso8601String(),
      'fecha_baja': null,
    };

    await _supabase.from(tabla).insert(payload);

    return Usuario(
      id: authId,
      nombre: nombre.trim(),
      email: emailNormalizado,
      rol: rol,
      activo: true,
      fechaAlta: now,
    );
  }

  @override
  Future<Usuario> actualizar({
    required String id,
    required String nombre,
    required String email,
    required RolUsuario rol,
    required bool activo,
    DateTime? fechaBaja,
    String? nuevaPassword,
  }) async {
    final emailNormalizado = email.trim().toLowerCase();
    final existente = await getById(id);
    if (existente == null) {
      throw const UsuarioValidationException('Usuario no encontrado');
    }

    final duplicado = await getByEmail(emailNormalizado);
    if (duplicado != null && duplicado.id != id) {
      throw const EmailDuplicadoException();
    }

    await _supabase.from(tabla).update({
      'nombre': nombre.trim(),
      'email': emailNormalizado,
      'rol': _rolToDb(rol),
      'activo': activo,
      'fecha_baja': fechaBaja?.toIso8601String(),
    }).eq('id', id);

    if (nuevaPassword != null && nuevaPassword.isNotEmpty) {
      if (_auth.currentUserId == id) {
        await _auth.actualizarPassword(nuevaPassword);
      }
    }

    final actualizado = await getById(id);
    return actualizado ??
        existente.copyWith(
          nombre: nombre.trim(),
          email: emailNormalizado,
          rol: rol,
          activo: activo,
          fechaBaja: fechaBaja,
        );
  }

  @override
  Future<void> darDeBaja(String id) async {
    final now = DateTime.now().toIso8601String();
    await _supabase.from(tabla).update({
      'activo': false,
      'fecha_baja': now,
    }).eq('id', id);

    await _supabase.from(tablaVeterinarios).update({
      'activo': false,
      'fecha_baja': now,
    }).eq('usuario_id', id);
  }

  @override
  Future<void> aprovisionarPerfilVeterinario({
    required String usuarioId,
    required String nombre,
    required String email,
    required bool activo,
  }) async {
    final existentes = await _supabase
        .from(tablaVeterinarios)
        .select('id')
        .eq('usuario_id', usuarioId);
    final filas = existentes as List;
    final fechaBaja = activo ? null : DateTime.now().toIso8601String();

    if (filas.isEmpty) {
      await _supabase.from(tablaVeterinarios).insert({
        'nombre': nombre.trim(),
        'email': email.trim().toLowerCase(),
        'usuario_id': usuarioId,
        'activo': activo,
        'fecha_baja': fechaBaja,
      });
      return;
    }

    final perfilId = (filas.first as Map)['id'] as String;
    await _supabase.from(tablaVeterinarios).update({
      'nombre': nombre.trim(),
      'email': email.trim().toLowerCase(),
      'activo': activo,
      'fecha_baja': fechaBaja,
    }).eq('id', perfilId);
  }

  @override
  Future<int> contarActivosPorRol(RolUsuario rol) async {
    if (rol == RolUsuario.administrador) {
      final a = await _supabase
          .from(tabla)
          .select('id')
          .eq('activo', true)
          .eq('rol', 'admin');
      final b = await _supabase
          .from(tabla)
          .select('id')
          .eq('activo', true)
          .eq('rol', 'administrador');
      final ids = <String>{};
      for (final f in (a as List)) {
        ids.add((f as Map)['id'] as String);
      }
      for (final f in (b as List)) {
        ids.add((f as Map)['id'] as String);
      }
      return ids.length;
    }
    final filas = await _supabase
        .from(tabla)
        .select('id')
        .eq('activo', true)
        .eq('rol', _rolToDb(rol));
    return (filas as List).length;
  }

  String _rolToDb(RolUsuario rol) {
    switch (rol) {
      case RolUsuario.administrador:
        return 'admin';
      case RolUsuario.veterinario:
        return 'veterinario';
      case RolUsuario.recepcionista:
        return 'recepcionista';
    }
  }
}
