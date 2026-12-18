import 'package:meta/meta.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';

/// Entidad de dominio que representa una mascota (paciente).
///
/// Es inmutable y no depende de la capa de persistencia (Hive).
@immutable
class Mascota {
  final String id;
  final String nombre;
  final Especie especie;
  final String? raza;
  final Sexo sexo;
  final DateTime? fechaNacimiento;
  final double? peso;
  final String? foto;
  final String propietarioId;
  final bool estado;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;

  /// Datos del dueño resueltos por JOIN (opcionales). Pueden ser `null` cuando
  /// la mascota se carga sin traer la relación de propietarios.
  final String? propietarioNombre;
  final String? propietarioApellido;
  final String? propietarioDni;

  const Mascota({
    required this.id,
    required this.nombre,
    required this.especie,
    required this.sexo,
    required this.propietarioId,
    this.raza,
    this.fechaNacimiento,
    this.peso,
    this.foto,
    this.estado = true,
    required this.fechaAlta,
    this.fechaBaja,
    this.propietarioNombre,
    this.propietarioApellido,
    this.propietarioDni,
  });

  /// Nombre completo del dueño (`"Juan Pérez"`), o `null` si no se resolvió.
  String? get propietarioNombreCompleto {
    final nombre = propietarioNombre?.trim() ?? '';
    final apellido = propietarioApellido?.trim() ?? '';
    final completo = '$nombre $apellido'.trim();
    return completo.isEmpty ? null : completo;
  }

  /// Descripción legible del dueño para selectores, p. ej.
  /// `"Juan Pérez (DNI: 12345678)"`. `null` si no hay datos del dueño.
  String? get propietarioDescripcion {
    final completo = propietarioNombreCompleto;
    final dni = propietarioDni?.trim();
    if (completo == null) {
      return (dni == null || dni.isEmpty) ? null : 'DNI: $dni';
    }
    if (dni == null || dni.isEmpty) return completo;
    return '$completo (DNI: $dni)';
  }

  /// Mascota vacía para inicializar formularios.
  factory Mascota.empty() => Mascota(
        id: '',
        nombre: '',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: '',
        fechaAlta: DateTime.now(),
      );

  /// Edad en años cumplidos. `null` si no hay fecha de nacimiento.
  int? get age {
    final fecha = fechaNacimiento;
    if (fecha == null) return null;

    final now = DateTime.now();
    var years = now.year - fecha.year;
    if (now.month < fecha.month ||
        (now.month == fecha.month && now.day < fecha.day)) {
      years--;
    }
    return years < 0 ? 0 : years;
  }

  /// Edad legible, por ejemplo "6 años 3 meses". `null` si no hay fecha.
  String? get ageDescription {
    final fecha = fechaNacimiento;
    if (fecha == null) return null;

    final now = DateTime.now();
    var years = now.year - fecha.year;
    var months = now.month - fecha.month;

    if (now.day < fecha.day) months--;
    if (months < 0) {
      years--;
      months += 12;
    }
    if (years < 0) return 'Menos de 1 mes';

    if (years == 0) {
      if (months <= 0) return 'Menos de 1 mes';
      return '$months ${months == 1 ? "mes" : "meses"}';
    }

    final yearText = '$years ${years == 1 ? "año" : "años"}';
    if (months <= 0) return yearText;
    return '$yearText $months ${months == 1 ? "mes" : "meses"}';
  }

  /// Indica si la mascota está activa (no dada de baja).
  bool get isActive => estado;

  /// Crea una copia con los campos editables reemplazados.
  ///
  /// `id`, `propietarioId` y `fechaAlta` son inmutables por regla de negocio.
  Mascota copyWith({
    String? nombre,
    Especie? especie,
    String? raza,
    Sexo? sexo,
    DateTime? fechaNacimiento,
    double? peso,
    String? foto,
    bool? estado,
    DateTime? fechaBaja,
    String? propietarioNombre,
    String? propietarioApellido,
    String? propietarioDni,
  }) {
    return Mascota(
      id: id,
      nombre: nombre ?? this.nombre,
      especie: especie ?? this.especie,
      raza: raza ?? this.raza,
      sexo: sexo ?? this.sexo,
      fechaNacimiento: fechaNacimiento ?? this.fechaNacimiento,
      peso: peso ?? this.peso,
      foto: foto ?? this.foto,
      propietarioId: propietarioId,
      estado: estado ?? this.estado,
      fechaAlta: fechaAlta,
      fechaBaja: fechaBaja ?? this.fechaBaja,
      propietarioNombre: propietarioNombre ?? this.propietarioNombre,
      propietarioApellido: propietarioApellido ?? this.propietarioApellido,
      propietarioDni: propietarioDni ?? this.propietarioDni,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Mascota &&
        other.id == id &&
        other.nombre == nombre &&
        other.especie == especie &&
        other.raza == raza &&
        other.sexo == sexo &&
        other.fechaNacimiento == fechaNacimiento &&
        other.peso == peso &&
        other.foto == foto &&
        other.propietarioId == propietarioId &&
        other.estado == estado &&
        other.fechaAlta == fechaAlta &&
        other.fechaBaja == fechaBaja &&
        other.propietarioNombre == propietarioNombre &&
        other.propietarioApellido == propietarioApellido &&
        other.propietarioDni == propietarioDni;
  }

  @override
  int get hashCode => Object.hash(
        id,
        nombre,
        especie,
        raza,
        sexo,
        fechaNacimiento,
        peso,
        foto,
        propietarioId,
        estado,
        fechaAlta,
        fechaBaja,
        propietarioNombre,
        propietarioApellido,
        propietarioDni,
      );

  @override
  String toString() {
    return 'Mascota(id: $id, nombre: $nombre, especie: ${especie.name}, '
        'raza: $raza, sexo: ${sexo.name}, fechaNacimiento: $fechaNacimiento, '
        'peso: $peso, propietarioId: $propietarioId, estado: $estado, '
        'fechaAlta: $fechaAlta, fechaBaja: $fechaBaja)';
  }
}
