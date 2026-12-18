import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_auth_repository.dart';
import 'package:veteproyecto/features/usuarios/domain/repositories/i_usuarios_repository.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/bootstrap_admin_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/iniciar_sesion_usecase.dart';

class SesionState {
  final Usuario? usuario;
  final bool hayUsuarios;

  /// Indica que se abrió un enlace de recuperación de contraseña y falta fijar
  /// la nueva. Mientras sea `true`, el router fuerza `/restablecer-password`.
  final bool recuperacionPassword;

  const SesionState({
    this.usuario,
    required this.hayUsuarios,
    this.recuperacionPassword = false,
  });

  bool get autenticado => usuario != null;

  SesionState copyWith({
    Usuario? usuario,
    bool? hayUsuarios,
    bool? recuperacionPassword,
    bool limpiarUsuario = false,
  }) {
    return SesionState(
      usuario: limpiarUsuario ? null : (usuario ?? this.usuario),
      hayUsuarios: hayUsuarios ?? this.hayUsuarios,
      recuperacionPassword: recuperacionPassword ?? this.recuperacionPassword,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SesionState &&
        other.usuario == usuario &&
        other.hayUsuarios == hayUsuarios &&
        other.recuperacionPassword == recuperacionPassword;
  }

  @override
  int get hashCode => Object.hash(usuario, hayUsuarios, recuperacionPassword);
}

class SesionNotifier extends StateNotifier<SesionState> {
  final IniciarSesionUseCase _iniciarSesion;
  final BootstrapAdminUseCase _bootstrapAdmin;
  final IAuthRepository _authRepository;
  final IUsuariosRepository _repository;

  SesionNotifier({
    required IniciarSesionUseCase iniciarSesion,
    required BootstrapAdminUseCase bootstrapAdmin,
    required IAuthRepository authRepository,
    required IUsuariosRepository repository,
    required bool hayUsuarios,
  })  : _iniciarSesion = iniciarSesion,
        _bootstrapAdmin = bootstrapAdmin,
        _authRepository = authRepository,
        _repository = repository,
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

  void logout() {
    unawaited(_authRepository.cerrarSesion());
    state = state.copyWith(limpiarUsuario: true, recuperacionPassword: false);
  }

  /// Marca que hay un enlace de recuperación abierto: el router debe llevar al
  /// usuario a fijar la nueva contraseña.
  void iniciarRecuperacionPassword() {
    state = state.copyWith(recuperacionPassword: true);
  }

  /// Limpia el estado de recuperación sin cerrar la sesión de Supabase. Se usa
  /// cuando llega un cierre de sesión y para desistir del flujo.
  void cancelarRecuperacionPassword() {
    state = state.copyWith(recuperacionPassword: false);
  }

  /// Cierra la sesión de recuperación abierta por Supabase y vuelve a un estado
  /// limpio, listo para que el usuario inicie sesión con su nueva contraseña.
  Future<void> cerrarSesionRecuperacion() async {
    state = state.copyWith(limpiarUsuario: true, recuperacionPassword: false);
    await _authRepository.cerrarSesion();
  }

  Future<void> revalidarSesion() async {
    final enSesion = state.usuario;
    if (enSesion == null) return;

    final vigente = await _authRepository.usuarioActual();
    final hayUsuarios = await _repository.hayUsuarios();
    if (vigente == null || !vigente.activo) {
      state = SesionState(hayUsuarios: hayUsuarios);
      return;
    }
    if (vigente != enSesion || hayUsuarios != state.hayUsuarios) {
      state = SesionState(usuario: vigente, hayUsuarios: hayUsuarios);
    }
  }
}
