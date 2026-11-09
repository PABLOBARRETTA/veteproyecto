class Propietario {
  final String id;
  final String nombre;
  final String apellido;
  final String? dni;
  final String telefono;
  final String? email;
  final String? direccion;
  final bool estado;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;

  const Propietario({
    required this.id,
    required this.nombre,
    required this.apellido,
    this.dni,
    required this.telefono,
    this.email,
    this.direccion,
    this.estado = true,
    required this.fechaAlta,
    this.fechaBaja,
  });

  Propietario copyWith({
    String? id,
    String? nombre,
    String? apellido,
    String? dni,
    String? telefono,
    String? email,
    String? direccion,
    bool? estado,
    DateTime? fechaAlta,
    DateTime? fechaBaja,
    bool clearDni = false,
    bool clearEmail = false,
    bool clearDireccion = false,
    bool clearFechaBaja = false,
  }) {
    return Propietario(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      apellido: apellido ?? this.apellido,
      dni: clearDni ? null : (dni ?? this.dni),
      telefono: telefono ?? this.telefono,
      email: clearEmail ? null : (email ?? this.email),
      direccion: clearDireccion ? null : (direccion ?? this.direccion),
      estado: estado ?? this.estado,
      fechaAlta: fechaAlta ?? this.fechaAlta,
      fechaBaja: clearFechaBaja ? null : (fechaBaja ?? this.fechaBaja),
    );
  }
}