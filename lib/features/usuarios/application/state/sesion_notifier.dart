import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/bootstrap_admin_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/iniciar_sesion_usecase.dart';

/// Estado de la sesión en memoria (REQ-062).
///
/// `hayUsuarios` se fija en el constructor para que el redirect inicial no
/// dependa de un `FutureProvider` (REQ-063).
class SesionState {
  final Usuario? usuario;
  final bool hayUsuarios;

  const SesionState({this.usuario, required this.hayUsuarios});

  bool get autenticado => usuario != null;

  SesionState copyWith({
    Usuario? usuario,
    bool? hayUsuarios,
    bool limpiarUsuario = false,
  }) {
    return SesionState(
      usuario: limpiarUsuario ? null : (usuario ?? this.usuario),
      hayUsuarios: hayUsuarios ?? this.hayUsuarios,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SesionState &&
        other.usuario == usuario &&
        other.hayUsuarios == hayUsuarios;
  }

  @override
  int get hashCode => Object.hash(usuario, hayUsuarios);
}

/// Sesión en memoria: login, logout y bootstrap del primer administrador.
///
/// Las excepciones de negocio de los use cases se propagan sin abrir sesión.
class SesionNotifier extends StateNotifier<SesionState> {
  final IniciarSesionUseCase _iniciarSesion;
  final BootstrapAdminUseCase _bootstrapAdmin;

  SesionNotifier({
    required IniciarSesionUseCase iniciarSesion,
    required BootstrapAdminUseCase bootstrapAdmin,
    required bool hayUsuarios,
  })  : _iniciarSesion = iniciarSesion,
        _bootstrapAdmin = bootstrapAdmin,
        super(SesionState(hayUsuarios: hayUsuarios));

  Future<Usuario> login({
    required String email,
    required String password,
  }) async {
    final usuario = await _iniciarSesion(email: email, password: password);
    state = SesionState(usuario: usuario, hayUsuarios: true);
    return usuario;
  }

  Future<Usuario> bootstrap({
    required String nombre,
    required String email,
    required String password,
  }) async {
    final usuario = await _bootstrapAdmin(
      nombre: nombre,
      email: email,
      password: password,
    );
    state = SesionState(usuario: usuario, hayUsuarios: true);
    return usuario;
  }

  /// Cierra la sesión y conserva el dato de bootstrap (REQ-062).
  void logout() {
    state = state.copyWith(limpiarUsuario: true);
  }
}
