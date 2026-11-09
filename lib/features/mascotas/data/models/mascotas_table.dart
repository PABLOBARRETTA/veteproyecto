import 'package:uuid/uuid.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';

class MascotaCollection {
  String id;
  String nombre;
  Especie especie;
  String? raza;
  Sexo sexo;
  DateTime? fechaNacimiento;
  double? peso;
  String? foto;
  String propietarioId;
  bool estado;
  DateTime fechaAlta;
  DateTime? fechaBaja;

  MascotaCollection({
    String? id,
    required this.nombre,
    required this.especie,
    required this.sexo,
    required this.propietarioId,
    this.raza,
    this.fechaNacimiento,
    this.peso,
    this.foto,
    this.estado = true,
    DateTime? fechaAlta,
    this.fechaBaja,
  })  : id = id ?? Uuid().v4(),
        fechaAlta = fechaAlta ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'nombre': nombre,
        'especie': especie.name,
        'raza': raza,
        'sexo': sexo.name,
        'fechaNacimiento': fechaNacimiento?.toIso8601String(),
        'peso': peso,
        'foto': foto,
        'propietarioId': propietarioId,
        'estado': estado,
        'fechaAlta': fechaAlta.toIso8601String(),
        'fechaBaja': fechaBaja?.toIso8601String(),
      };

  factory MascotaCollection.fromMap(Map<dynamic, dynamic> map) =>
      MascotaCollection(
        id: map['id'],
        nombre: map['nombre'],
        especie: Especie.values.byName(map['especie']),
        raza: map['raza'],
        sexo: Sexo.values.byName(map['sexo']),
        fechaNacimiento: map['fechaNacimiento'] != null
            ? DateTime.parse(map['fechaNacimiento'])
            : null,
        peso: map['peso']?.toDouble(),
        foto: map['foto'] as String?,
        propietarioId: map['propietarioId'],
        estado: map['estado'] ?? true,
        fechaAlta: DateTime.parse(map['fechaAlta']),
        fechaBaja: map['fechaBaja'] != null
            ? DateTime.parse(map['fechaBaja'])
            : null,
      );
}