import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/usuarios/application/state/sesion_notifier.dart';
import 'package:veteproyecto/features/usuarios/data/models/usuario_collection.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';
import 'package:veteproyecto/features/usuarios/domain/roles/matriz_permisos.dart';
import 'package:veteproyecto/features/usuarios/domain/services/password_hasher.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/actualizar_usuario_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/bootstrap_admin_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/crear_usuario_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/dar_de_baja_usuario_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/iniciar_sesion_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/listar_usuarios_usecase.dart';
import 'package:veteproyecto/features/usuarios/infrastructure/persistence/usuarios_dao.dart';
import 'package:veteproyecto/features/usuarios/infrastructure/repositories/usuarios_repository_impl.dart';

/// DAO sobre la caja `usuarios`, abierta en `openHiveDatabase()` antes de
/// `runApp` (Slice 2).
final usuariosDaoProvider = Provider<UsuariosDao>((ref) {
  return UsuariosDao(Hive.box<UsuarioCollection>('usuarios'));
});

final usuariosRepositoryProvider = Provider<IUsuariosRepository>((ref) {
  return UsuariosRepositoryImpl(ref.read(usuariosDaoProvider));
});

final passwordHasherProvider = Provider<PasswordHasher>((ref) {
  return const PasswordHasher();
});

final iniciarSesionUseCaseProvider = Provider<IniciarSesionUseCase>((ref) {
  return IniciarSesionUseCase(
    ref.read(usuariosRepositoryProvider),
    ref.read(passwordHasherProvider),
  );
});

final bootstrapAdminUseCaseProvider = Provider<BootstrapAdminUseCase>((ref) {
  return BootstrapAdminUseCase(
    ref.read(usuariosRepositoryProvider),
    ref.read(passwordHasherProvider),
  );
});

final listarUsuariosUseCaseProvider = Provider<ListarUsuariosUseCase>((ref) {
  return ListarUsuariosUseCase(ref.read(usuariosRepositoryProvider));
});

final crearUsuarioUseCaseProvider = Provider<CrearUsuarioUseCase>((ref) {
  return CrearUsuarioUseCase(
    ref.read(usuariosRepositoryProvider),
    ref.read(passwordHasherProvider),
  );
});

final actualizarUsuarioUseCaseProvider =
    Provider<ActualizarUsuarioUseCase>((ref) {
  return ActualizarUsuarioUseCase(
    ref.read(usuariosRepositoryProvider),
    ref.read(passwordHasherProvider),
  );
});

final darDeBajaUsuarioUseCaseProvider =
    Provider<DarDeBajaUsuarioUseCase>((ref) {
  return DarDeBajaUsuarioUseCase(ref.read(usuariosRepositoryProvider));
});

final usuariosListProvider = FutureProvider.autoDispose
    .family<List<Usuario>, String?>((ref, query) {
  return ref.read(listarUsuariosUseCaseProvider).call(query: query);
});

/// Sesión en memoria (REQ-062). `hayUsuarios` se lee sincrónicamente del DAO
/// para habilitar el redirect inicial sin esperas (REQ-063).
final sesionProvider = StateNotifierProvider<SesionNotifier, SesionState>((ref) {
  final repository = ref.read(usuariosRepositoryProvider);
  return SesionNotifier(
    iniciarSesion: ref.read(iniciarSesionUseCaseProvider),
    bootstrapAdmin: ref.read(bootstrapAdminUseCaseProvider),
    hayUsuarios: repository.hayUsuarios,
  );
});

final usuarioActualProvider = Provider<Usuario?>((ref) {
  return ref.watch(sesionProvider).usuario;
});

final hayUsuariosProvider = Provider<bool>((ref) {
  return ref.watch(sesionProvider).hayUsuarios;
});

/// Permisos efectivos del usuario autenticado (REQ-091).
///
/// Sin sesión o con una cuenta inactiva, el conjunto es vacío.
final permisosProvider = Provider<Set<Permiso>>((ref) {
  final usuario = ref.watch(usuarioActualProvider);
  if (usuario == null || !usuario.activo) return const <Permiso>{};
  return MatrizPermisos.de(usuario.rol);
});

final puedeProvider = Provider.family<bool, Permiso>((ref, permiso) {
  return ref.watch(permisosProvider).contains(permiso);
});
