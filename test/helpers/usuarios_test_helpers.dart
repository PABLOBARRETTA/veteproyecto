import 'package:veteproyecto/features/usuarios/application/state/sesion_notifier.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_auth_repository.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/bootstrap_admin_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/iniciar_sesion_usecase.dart';

const String testPassword = 'Secreta123';

Usuario buildUsuario({
  String id = 'user-1',
  String nombre = 'Ana',
  String email = 'ana@vet.com',
  RolUsuario rol = RolUsuario.administrador,
  bool activo = true,
  String password = testPassword,
}) {
  return Usuario(
    id: id,
    nombre: nombre,
    email: email,
    rol: rol,
    activo: activo,
    fechaAlta: DateTime(2024, 1, 1),
    fechaBaja: activo ? null : DateTime(2024, 2, 1),
  );
}

class FakeUsuariosRepository implements IUsuariosRepository {
  FakeUsuariosRepository({List<Usuario> usuarios = const []})
      : _usuarios = List<Usuario>.of(usuarios);

  final List<Usuario> _usuarios;

  int createCount = 0;
  int updateCount = 0;
  int aprovisionarCount = 0;
  String? lastAprovisionarUsuarioId;
  String? lastAprovisionarNombre;
  String? lastAprovisionarEmail;
  bool? lastAprovisionarActivo;

  @override
  Future<bool> hayUsuarios() async => _usuarios.isNotEmpty;

  @override
  Future<List<Usuario>> getAll() async => List<Usuario>.of(_usuarios);

  @override
  Future<Usuario?> getById(String id) async {
    for (final usuario in _usuarios) {
      if (usuario.id == id) return usuario;
    }
    return null;
  }

  @override
  Future<Usuario?> getByEmail(String emailNormalizado) async {
    final objetivo = emailNormalizado.trim().toLowerCase();
    for (final usuario in _usuarios) {
      if (usuario.email.trim().toLowerCase() == objetivo) return usuario;
    }
    return null;
  }

  @override
  Future<Usuario> crear({
    required String nombre,
    required String email,
    required String password,
    required RolUsuario rol,
  }) async {
    final existente = await getByEmail(email);
    if (existente != null) throw const EmailDuplicadoException();
    createCount++;
    final usuario = Usuario(
      id: 'new-${_usuarios.length + 1}',
      nombre: nombre,
      email: email.trim().toLowerCase(),
      rol: rol,
      activo: true,
      fechaAlta: DateTime(2024, 1, 1),
    );
    _usuarios.add(usuario);
    return usuario;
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
    updateCount++;
    final index = _usuarios.indexWhere((u) => u.id == id);
    if (index < 0) {
      throw const UsuarioValidationException('Usuario no encontrado');
    }
    final dup = await getByEmail(email);
    if (dup != null && dup.id != id) throw const EmailDuplicadoException();
    final actualizado = _usuarios[index].copyWith(
      nombre: nombre,
      email: email.trim().toLowerCase(),
      rol: rol,
      activo: activo,
      fechaBaja: fechaBaja,
    );
    _usuarios[index] = actualizado;
    return actualizado;
  }

  @override
  Future<void> darDeBaja(String id) async {
    final index = _usuarios.indexWhere((u) => u.id == id);
    if (index < 0) return;
    _usuarios[index] = _usuarios[index].copyWith(
      activo: false,
      fechaBaja: DateTime.now(),
    );
  }

  @override
  Future<int> contarActivosPorRol(RolUsuario rol) async {
    return _usuarios.where((u) => u.activo && u.rol == rol).length;
  }

  @override
  Future<void> aprovisionarPerfilVeterinario({
    required String usuarioId,
    required String nombre,
    required String email,
    required bool activo,
  }) async {
    aprovisionarCount++;
    lastAprovisionarUsuarioId = usuarioId;
    lastAprovisionarNombre = nombre;
    lastAprovisionarEmail = email;
    lastAprovisionarActivo = activo;
  }
}

class FakeIniciarSesionUseCase implements IniciarSesionUseCase {
  FakeIniciarSesionUseCase({this.usuario, this.error});

  Usuario? usuario;
  Object? error;

  String? lastEmail;
  String? lastPassword;
  int callCount = 0;

  @override
  Future<Usuario> call({
    required String email,
    required String password,
  }) async {
    callCount++;
    lastEmail = email;
    lastPassword = password;
    if (error != null) throw error!;
    return usuario!;
  }
}

class FakeAuthRepository implements IAuthRepository {
  FakeAuthRepository({this.usuario, this.actual, this.error});

  Usuario? usuario;
  Usuario? actual;
  Object? error;

  String password = testPassword;
  String? lastEmail;
  String? lastPassword;
  int loginCount = 0;
  int logoutCount = 0;

  @override
  Future<Usuario> iniciarSesion({
    required String email,
    required String password,
  }) async {
    loginCount++;
    lastEmail = email;
    lastPassword = password;
    if (error != null) throw error!;
    if (usuario == null || password != this.password) {
      throw const CredencialesInvalidasException();
    }
    return usuario!;
  }

  @override
  Future<Usuario?> usuarioActual() async => actual ?? usuario;

  @override
  Future<void> cerrarSesion() async {
    logoutCount++;
    actual = null;
  }

  int recuperacionCount = 0;
  String? lastRecuperacionEmail;
  String? lastNuevaPassword;

  @override
  Future<void> solicitarRecuperacionPassword({required String email}) async {
    recuperacionCount++;
    lastRecuperacionEmail = email;
    if (error != null) throw error!;
  }

  @override
  Future<void> restablecerPassword(String nuevaPassword) async {
    lastNuevaPassword = nuevaPassword;
    if (error != null) throw error!;
  }
}

class FakeBootstrapAdminUseCase implements BootstrapAdminUseCase {
  FakeBootstrapAdminUseCase({this.usuario, this.error});

  Usuario? usuario;
  Object? error;

  String? lastNombre;
  String? lastEmail;
  String? lastPassword;
  int callCount = 0;

  @override
  Future<Usuario> call({
    required String nombre,
    required String email,
    required String password,
  }) async {
    callCount++;
    lastNombre = nombre;
    lastEmail = email;
    lastPassword = password;
    if (error != null) throw error!;
    return usuario!;
  }
}

SesionNotifier buildSesionNotifier({
  IniciarSesionUseCase? iniciarSesion,
  BootstrapAdminUseCase? bootstrapAdmin,
  IAuthRepository? authRepository,
  IUsuariosRepository? repository,
  bool hayUsuarios = false,
}) {
  return SesionNotifier(
    iniciarSesion: iniciarSesion ?? FakeIniciarSesionUseCase(),
    bootstrapAdmin: bootstrapAdmin ?? FakeBootstrapAdminUseCase(),
    authRepository: authRepository ?? FakeAuthRepository(),
    repository: repository ?? FakeUsuariosRepository(),
    hayUsuarios: hayUsuarios,
  );
}

