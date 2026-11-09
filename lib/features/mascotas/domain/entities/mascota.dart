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
  });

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
        other.fechaBaja == fechaBaja;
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
      );

  @override
  String toString() {
    return 'Mascota(id: $id, nombre: $nombre, especie: ${especie.name}, '
        'raza: $raza, sexo: ${sexo.name}, fechaNacimiento: $fechaNacimiento, '
        'peso: $peso, propietarioId: $propietarioId, estado: $estado, '
        'fechaAlta: $fechaAlta, fechaBaja: $fechaBaja)';
  }
}
