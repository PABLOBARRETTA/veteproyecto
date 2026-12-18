import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:veteproyecto/config/env.dart';
import 'package:veteproyecto/core/providers/supabase_provider.dart';
import 'package:veteproyecto/features/usuarios/application/state/sesion_notifier.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_auth_repository.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';
import 'package:veteproyecto/features/usuarios/domain/roles/matriz_permisos.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/actualizar_usuario_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/bootstrap_admin_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/crear_usuario_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/dar_de_baja_usuario_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/iniciar_sesion_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/listar_usuarios_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/restablecer_password_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/solicitar_recuperacion_password_usecase.dart';
import 'package:veteproyecto/features/usuarios/infrastructure/datasources/auth_supabase_datasource.dart';
import 'package:veteproyecto/features/usuarios/infrastructure/repositories/auth_repository_impl.dart';
import 'package:veteproyecto/features/usuarios/infrastructure/repositories/usuarios_repository_supabase_impl.dart';

final authSupabaseDataSourceProvider = Provider<AuthSupabaseDataSource>((ref) {
  return AuthSupabaseDataSource(
    supabase: ref.watch(supabaseClientProvider),
    supabaseUrl: Env.supabaseUrl,
    supabaseAnonKey: Env.supabaseAnonKey,
  );
});

final usuariosRepositoryProvider = Provider<IUsuariosRepository>((ref) {
  return UsuariosRepositorySupabaseImpl(
    supabase: ref.watch(supabaseClientProvider),
    auth: ref.watch(authSupabaseDataSourceProvider),
  );
});

final authRepositoryProvider = Provider<IAuthRepository>((ref) {
  return AuthRepositoryImpl(ref.watch(authSupabaseDataSourceProvider));
});

final iniciarSesionUseCaseProvider = Provider<IniciarSesionUseCase>((ref) {
  return IniciarSesionUseCase(ref.read(authRepositoryProvider));
});

final solicitarRecuperacionPasswordUseCaseProvider =
    Provider<SolicitarRecuperacionPasswordUseCase>((ref) {
  return SolicitarRecuperacionPasswordUseCase(ref.read(authRepositoryProvider));
});

final restablecerPasswordUseCaseProvider =
    Provider<RestablecerPasswordUseCase>((ref) {
  return RestablecerPasswordUseCase(ref.read(authRepositoryProvider));
});

final bootstrapAdminUseCaseProvider = Provider<BootstrapAdminUseCase>((ref) {
  return BootstrapAdminUseCase(
    ref.read(usuariosRepositoryProvider),
    ref.read(authSupabaseDataSourceProvider),
  );
});

final listarUsuariosUseCaseProvider = Provider<ListarUsuariosUseCase>((ref) {
  return ListarUsuariosUseCase(ref.read(usuariosRepositoryProvider));
});

final crearUsuarioUseCaseProvider = Provider<CrearUsuarioUseCase>((ref) {
  return CrearUsuarioUseCase(ref.read(usuariosRepositoryProvider));
});

final actualizarUsuarioUseCaseProvider = Provider<ActualizarUsuarioUseCase>((ref) {
  return ActualizarUsuarioUseCase(ref.read(usuariosRepositoryProvider));
});

final darDeBajaUsuarioUseCaseProvider = Provider<DarDeBajaUsuarioUseCase>((ref) {
  return DarDeBajaUsuarioUseCase(ref.read(usuariosRepositoryProvider));
});

final usuariosListProvider = FutureProvider.autoDispose
    .family<List<Usuario>, String?>((ref, query) {
  return ref.read(listarUsuariosUseCaseProvider).call(query: query);
});

/// Valor inicial calculado en main (antes de runApp) para el redirect.
final hayUsuariosInicialProvider = Provider<bool>((ref) => true);

final sesionProvider = StateNotifierProvider<SesionNotifier, SesionState>((ref) {
  final repository = ref.read(usuariosRepositoryProvider);
  final notifier = SesionNotifier(
    iniciarSesion: ref.read(iniciarSesionUseCaseProvider),
    bootstrapAdmin: ref.read(bootstrapAdminUseCaseProvider),
    authRepository: ref.read(authRepositoryProvider),
    repository: repository,
    hayUsuarios: ref.read(hayUsuariosInicialProvider),
  );

  // Escucha los eventos de Supabase Auth. Cuando el usuario abre el enlace de
  // recuperación, Supabase emite `passwordRecovery`: avisamos al estado para
  // que el router lo lleve a fijar la nueva contraseña.
  final supabase = ref.watch(supabaseClientProvider);
  final subscription = supabase.auth.onAuthStateChange.listen(
    (authState) {
      switch (authState.event) {
        case AuthChangeEvent.passwordRecovery:
          notifier.iniciarRecuperacionPassword();
          break;
        case AuthChangeEvent.signedOut:
          notifier.cancelarRecuperacionPassword();
          break;
        default:
          break;
      }
    },
    onError: (_) {},
  );
  ref.onDispose(subscription.cancel);

  return notifier;
});

final usuarioActualProvider = Provider<Usuario?>((ref) {
  return ref.watch(sesionProvider).usuario;
});

final hayUsuariosProvider = Provider<bool>((ref) {
  return ref.watch(sesionProvider).hayUsuarios;
});

final permisosProvider = Provider<Set<Permiso>>((ref) {
  final usuario = ref.watch(usuarioActualProvider);
  if (usuario == null || !usuario.activo) return const <Permiso>{};
  return MatrizPermisos.de(usuario.rol);
});

final puedeProvider = Provider.family<bool, Permiso>((ref, permiso) {
  return ref.watch(permisosProvider).contains(permiso);
});
