import 'package:meta/meta.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';

/// Entidad de dominio que representa una cuenta de usuario.
///
/// Es inmutable y no depende de la capa de persistencia. Solo almacena el
/// `salt` y el hash derivado: la contraseña en claro nunca forma parte del
/// modelo (REQ-061).
@immutable
class Usuario {
  final String id;
  final String nombre;
  final String email;
  final RolUsuario rol;
  final String salt;
  final String passwordHash;
  final bool activo;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;

  const Usuario({
    required this.id,
    required this.nombre,
    required this.email,
    required this.rol,
    required this.salt,
    required this.passwordHash,
    this.activo = true,
    required this.fechaAlta,
    this.fechaBaja,
  });

  /// Indica si el usuario puede iniciar sesión.
  bool get isActive => activo;

  /// Crea una copia con los campos editables reemplazados.
  ///
  /// `id` y `fechaAlta` son inmutables por regla de negocio.
  Usuario copyWith({
    String? nombre,
    String? email,
    RolUsuario? rol,
    String? salt,
    String? passwordHash,
    bool? activo,
    DateTime? fechaBaja,
  }) {
    return Usuario(
      id: id,
      nombre: nombre ?? this.nombre,
      email: email ?? this.email,
      rol: rol ?? this.rol,
      salt: salt ?? this.salt,
      passwordHash: passwordHash ?? this.passwordHash,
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
        other.salt == salt &&
        other.passwordHash == passwordHash &&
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
        salt,
        passwordHash,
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
