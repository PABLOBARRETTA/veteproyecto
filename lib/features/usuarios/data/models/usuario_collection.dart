import 'package:hive/hive.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

part 'usuario_collection.g.dart';

/// Modelo de persistencia de usuarios en Hive (typeId 7, caja `usuarios`).
///
/// El rol se guarda como `String` para evitar un adapter adicional. Un valor
/// desconocido se interpreta como `recepcionista` (mínimo privilegio, REQ-090).
@HiveType(typeId: 7, adapterName: 'UsuarioCollectionAdapter')
class UsuarioCollection extends HiveObject {
  UsuarioCollection({
    required this.id,
    required this.nombre,
    required this.email,
    required this.rol,
    required this.salt,
    required this.passwordHash,
    required this.activo,
    required this.fechaAlta,
    this.fechaBaja,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String nombre;

  @HiveField(2)
  final String email;

  @HiveField(3)
  final String rol;

  @HiveField(4)
  final String salt;

  @HiveField(5)
  final String passwordHash;

  @HiveField(6)
  final bool activo;

  @HiveField(7)
  final DateTime fechaAlta;

  @HiveField(8)
  final DateTime? fechaBaja;

  /// Convierte una entidad de dominio a su representación persistible.
  ///
  /// El email se normaliza (`trim().toLowerCase()`) para que la unicidad no
  /// dependa de mayúsculas ni espacios (REQ-081).
  factory UsuarioCollection.fromEntity(Usuario entity) {
    return UsuarioCollection(
      id: entity.id,
      nombre: entity.nombre,
      email: _normalizarEmail(entity.email),
      rol: entity.rol.name,
      salt: entity.salt,
      passwordHash: entity.passwordHash,
      activo: entity.activo,
      fechaAlta: entity.fechaAlta,
      fechaBaja: entity.fechaBaja,
    );
  }

  /// Convierte el registro persistido a la entidad de dominio.
  Usuario toEntity() {
    return Usuario(
      id: id,
      nombre: nombre,
      email: email,
      rol: _parseRol(rol),
      salt: salt,
      passwordHash: passwordHash,
      activo: activo,
      fechaAlta: fechaAlta,
      fechaBaja: fechaBaja,
    );
  }

  /// Devuelve una copia con los campos editables reemplazados.
  UsuarioCollection copyWith({
    String? nombre,
    String? email,
    String? rol,
    String? salt,
    String? passwordHash,
    bool? activo,
    DateTime? fechaBaja,
  }) {
    return UsuarioCollection(
      id: id,
      nombre: nombre ?? this.nombre,
      email: email == null ? this.email : _normalizarEmail(email),
      rol: rol ?? this.rol,
      salt: salt ?? this.salt,
      passwordHash: passwordHash ?? this.passwordHash,
      activo: activo ?? this.activo,
      fechaAlta: fechaAlta,
      fechaBaja: fechaBaja ?? this.fechaBaja,
    );
  }

  static String _normalizarEmail(String email) =>
      email.trim().toLowerCase();

  static RolUsuario _parseRol(String value) {
    for (final rol in RolUsuario.values) {
      if (rol.name == value) return rol;
    }
    return RolUsuario.recepcionista;
  }
}
