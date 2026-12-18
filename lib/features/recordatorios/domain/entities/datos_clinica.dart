import 'package:meta/meta.dart';
import 'package:veteproyecto/features/configuracion/domain/entities/clinica_config.dart';

/// Datos de contacto de la clínica usados para cerrar los recordatorios.
@immutable
class DatosClinica {
  final String nombre;
  final String telefono;
  final String? direccion;

  const DatosClinica({
    required this.nombre,
    required this.telefono,
    this.direccion,
  });

  /// Proyecta la configuración institucional a los datos de contacto que
  /// consumen los recordatorios.
  factory DatosClinica.desdeClinicaConfig(ClinicaConfig config) {
    return DatosClinica(
      nombre: config.nombre,
      telefono: config.telefono,
      direccion: config.direccion,
    );
  }

  /// Datos por defecto de la clínica.
  static const DatosClinica porDefecto = DatosClinica(
    nombre: 'Vete Proyecto',
    telefono: '02302-456891',
  );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DatosClinica &&
        other.nombre == nombre &&
        other.telefono == telefono &&
        other.direccion == direccion;
  }

  @override
  int get hashCode => Object.hash(nombre, telefono, direccion);
}
