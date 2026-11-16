import 'package:veteproyecto/features/usuarios/application/state/sesion_notifier.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';
import 'package:veteproyecto/features/usuarios/domain/services/password_hasher.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/bootstrap_admin_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/iniciar_sesion_usecase.dart';

/// Contraseña usada por los fakes de los tests.
const String testPassword = 'Secreta123';

/// Hasher liviano para que los tests no paguen 20.000 iteraciones.
const PasswordHasher testHasher = PasswordHasher(iteraciones: 50);

/// Construye un usuario con salt y hash reales derivados de [password].
Usuario buildUsuario({
  String id = 'user-1',
  String nombre = 'Ana',
  String email = 'ana@vet.com',
  RolUsuario rol = RolUsuario.administrador,
  bool activo = true,
  String password = testPassword,
  PasswordHasher hasher = testHasher,
}) {
  final salt = hasher.generarSalt();
  return Usuario(
    id: id,
    nombre: nombre,
    email: email,
    rol: rol,
    salt: salt,
    passwordHash: hasher.hashear(password, salt),
    activo: activo,
    fechaAlta: DateTime(2024, 1, 1),
    fechaBaja: activo ? null : DateTime(2024, 2, 1),
  );
}

/// Repositorio en memoria que implementa [IUsuariosRepository].
class FakeUsuariosRepository implements IUsuariosRepository {
  FakeUsuariosRepository({List<Usuario> usuarios = const []})
      : _usuarios = List<Usuario>.of(usuarios);

  final List<Usuario> _usuarios;

  int saveCount = 0;

  @override
  bool get hayUsuarios => _usuarios.isNotEmpty;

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
  Future<void> save(Usuario usuario) async {
    saveCount++;
    final index = _usuarios.indexWhere((u) => u.id == usuario.id);
    if (index >= 0) {
      _usuarios[index] = usuario;
    } else {
      _usuarios.add(usuario);
    }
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
}

/// Fake de [IniciarSesionUseCase] configurable por test.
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

/// Fake de [BootstrapAdminUseCase] configurable por test.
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

/// Crea un [SesionNotifier] con use cases fake por defecto.
SesionNotifier buildSesionNotifier({
  IniciarSesionUseCase? iniciarSesion,
  BootstrapAdminUseCase? bootstrapAdmin,
  bool hayUsuarios = false,
}) {
  return SesionNotifier(
    iniciarSesion: iniciarSesion ?? FakeIniciarSesionUseCase(),
    bootstrapAdmin: bootstrapAdmin ?? FakeBootstrapAdminUseCase(),
    hayUsuarios: hayUsuarios,
  );
}
