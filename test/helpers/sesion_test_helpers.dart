import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/router/app_router.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/application/state/sesion_notifier.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/bootstrap_admin_usecase.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/iniciar_sesion_usecase.dart';

import 'usuarios_test_helpers.dart';

Usuario _usuario(RolUsuario rol, {bool activo = true}) {
  return buildUsuario(
    id: 'u-${rol.name}',
    nombre: rol.name,
    email: '${rol.name}@vet.com',
    rol: rol,
    activo: activo,
  );
}

/// Notifier fijo para tests de router/navegación (sin mutaciones).
class FixedSesionNotifier extends StateNotifier<SesionState>
    implements SesionNotifier {
  FixedSesionNotifier(super.state);

  @override
  Future<Usuario> login({required String email, required String password}) =>
      throw UnimplementedError();

  @override
  Future<Usuario> bootstrap({
    required String nombre,
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  void logout() {}
}

List<Override> sesionOverrides({
  Usuario? usuario,
  bool hayUsuarios = true,
}) {
  return [
    sesionProvider.overrideWith(
      (ref) => FixedSesionNotifier(
        SesionState(usuario: usuario, hayUsuarios: hayUsuarios),
      ),
    ),
  ];
}

List<Override> sesionOverridesAdmin() =>
    sesionOverrides(usuario: _usuario(RolUsuario.administrador));

List<Override> sesionOverridesVeterinario() =>
    sesionOverrides(usuario: _usuario(RolUsuario.veterinario));

List<Override> sesionOverridesRecepcionista() =>
    sesionOverrides(usuario: _usuario(RolUsuario.recepcionista));
