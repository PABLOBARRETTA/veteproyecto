import 'package:uuid/uuid.dart';

/// Entidad de dominio para veterinarios.
class Veterinario {
  final String id;
  final String nombre;
  final String? especialidad;
  final String? matricula;
  final String? telefono;
  final String? email;
  final String? usuarioId;
  final bool activo;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;

  Veterinario({
    required this.id,
    required this.nombre,
    this.especialidad,
    this.matricula,
    this.telefono,
    this.email,
    this.usuarioId,
    required this.activo,
    required this.fechaAlta,
    this.fechaBaja,
  }) {
    if (nombre.trim().length < 2) {
      throw ArgumentError('Nombre debe tener al menos 2 caracteres');
    }
  }

  /// Factory constructor con generación de UUID v4 y valores por defecto
  factory Veterinario.create({
    required String nombre,
    String? especialidad,
    String? matricula,
    String? telefono,
    String? email,
    String? usuarioId,
  }) {
    const uuid = Uuid();
    return Veterinario(
      id: uuid.v4(),
      nombre: nombre,
      especialidad: especialidad,
      matricula: matricula,
      telefono: telefono,
      email: email,
      usuarioId: usuarioId,
      activo: true,
      fechaAlta: DateTime.now(),
    );
  }

  /// Creates a copy of this Veterinario with the given fields replaced
  Veterinario copyWith({
    String? id,
    String? nombre,
    String? especialidad,
    String? matricula,
    String? telefono,
    String? email,
    String? usuarioId,
    bool? activo,
    DateTime? fechaAlta,
    DateTime? fechaBaja,
  }) {
    return Veterinario(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      especialidad: especialidad ?? this.especialidad,
      matricula: matricula ?? this.matricula,
      telefono: telefono ?? this.telefono,
      email: email ?? this.email,
      usuarioId: usuarioId ?? this.usuarioId,
      activo: activo ?? this.activo,
      fechaAlta: fechaAlta ?? this.fechaAlta,
      fechaBaja: fechaBaja ?? this.fechaBaja,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Veterinario && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
