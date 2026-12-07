import 'package:meta/meta.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';

/// Perfil de usuario de la app (datos en `public.usuarios`).
///
/// Las credenciales las gestiona Supabase Auth; la entidad no almacena
/// contraseñas ni hashes.
@immutable
class Usuario {
  final String id;
  final String nombre;
  final String email;
  final RolUsuario rol;
  final bool activo;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;

  const Usuario({
    required this.id,
    required this.nombre,
    required this.email,
    required this.rol,
    this.activo = true,
    required this.fechaAlta,
    this.fechaBaja,
  });

  bool get isActive => activo;

  Usuario copyWith({
    String? nombre,
    String? email,
    RolUsuario? rol,
    bool? activo,
    DateTime? fechaBaja,
  }) {
    return Usuario(
      id: id,
      nombre: nombre ?? this.nombre,
      email: email ?? this.email,
      rol: rol ?? this.rol,
      activo: activo ?? this.activo,
      fechaAlta: fechaAlta,
      fechaBaja: fechaBaja ?? this.fechaBaja,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Usuario &&
        other.id == id &&
        other.nombre == nombre &&
        other.email == email &&
        other.rol == rol &&
        other.activo == activo &&
        other.fechaAlta == fechaAlta &&
        other.fechaBaja == fechaBaja;
  }

  @override
  int get hashCode => Object.hash(
        id,
        nombre,
        email,
        rol,
        activo,
        fechaAlta,
        fechaBaja,
      );

  @override
  String toString() {
    return 'Usuario(id: $id, nombre: $nombre, email: $email, '
        'rol: ${rol.name}, activo: $activo, fechaAlta: $fechaAlta, '
        'fechaBaja: $fechaBaja)';
  }
}
