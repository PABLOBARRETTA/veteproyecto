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
    state = state.copyWith(limpiarUsuario: true);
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
