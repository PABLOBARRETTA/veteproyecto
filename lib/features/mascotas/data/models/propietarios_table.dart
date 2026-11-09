import 'package:uuid/uuid.dart';

class PropietarioCollection {
  String id;
  String nombre;
  String apellido;
  String? dni;
  String telefono;
  String? email;
  String? direccion;
  bool estado;
  DateTime fechaAlta;
  DateTime? fechaBaja;

  PropietarioCollection({
    String? id,
    required this.nombre,
    required this.apellido,
    this.dni,
    required this.telefono,
    this.email,
    this.direccion,
    this.estado = true,
    DateTime? fechaAlta,
    this.fechaBaja,
  })  : id = id ?? Uuid().v4(),
        fechaAlta = fechaAlta ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'nombre': nombre,
        'apellido': apellido,
        'dni': dni,
        'telefono': telefono,
        'email': email,
        'direccion': direccion,
        'estado': estado,
        'fechaAlta': fechaAlta.toIso8601String(),
        'fechaBaja': fechaBaja?.toIso8601String(),
      };

  factory PropietarioCollection.fromMap(Map<dynamic, dynamic> map) =>
      PropietarioCollection(
        id: map['id'] as String,
        nombre: map['nombre'] as String,
        apellido: map['apellido'] as String,
        dni: map['dni'] as String?,
        telefono: map['telefono'] as String,
        email: map['email'] as String?,
        direccion: map['direccion'] as String?,
        estado: map['estado'] as bool? ?? true,
        fechaAlta: DateTime.parse(map['fechaAlta'] as String),
        fechaBaja: map['fechaBaja'] != null
            ? DateTime.parse(map['fechaBaja'] as String)
            : null,
      );
}