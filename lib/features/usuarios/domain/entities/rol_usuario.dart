/// Roles disponibles en el sistema (REQ-090).
///
/// Catálogo fijo de v1: no se permiten roles personalizados.
enum RolUsuario {
  administrador,
  veterinario,
  recepcionista,
}

/// Nombre legible de cada rol para la UI.
extension RolUsuarioLabel on RolUsuario {
  String get label {
    switch (this) {
      case RolUsuario.administrador:
        return 'Administrador';
      case RolUsuario.veterinario:
        return 'Veterinario';
      case RolUsuario.recepcionista:
        return 'Recepcionista';
    }
  }
}
