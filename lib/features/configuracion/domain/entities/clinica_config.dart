import 'package:meta/meta.dart';

/// Datos institucionales de la clínica.
///
/// Es la fuente de verdad para los datos que aparecen en recordatorios,
/// comprobantes e historia clínica exportada. Se persiste como una fila única
/// (id = 1) en Supabase con espejo local para tolerar cortes de red.
@immutable
class ClinicaConfig {
  final String nombre;
  final String telefono;
  final String? direccion;
  final String? cuit;
  final String? email;
  final String? logoUrl;

  const ClinicaConfig({
    required this.nombre,
    required this.telefono,
    this.direccion,
    this.cuit,
    this.email,
    this.logoUrl,
  });

  /// Valores usados cuando todavía no se configuró la clínica.
  static const ClinicaConfig porDefecto = ClinicaConfig(
    nombre: 'Vete Proyecto',
    telefono: '02302-456891',
  );

  bool get esValida =>
      nombre.trim().isNotEmpty && telefono.trim().isNotEmpty;

  ClinicaConfig copyWith({
    String? nombre,
    String? telefono,
    String? direccion,
    String? cuit,
    String? email,
    String? logoUrl,
  }) {
    return ClinicaConfig(
      nombre: nombre ?? this.nombre,
      telefono: telefono ?? this.telefono,
      direccion: direccion ?? this.direccion,
      cuit: cuit ?? this.cuit,
      email: email ?? this.email,
      logoUrl: logoUrl ?? this.logoUrl,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ClinicaConfig &&
        other.nombre == nombre &&
        other.telefono == telefono &&
        other.direccion == direccion &&
        other.cuit == cuit &&
        other.email == email &&
        other.logoUrl == logoUrl;
  }

  @override
  int get hashCode =>
      Object.hash(nombre, telefono, direccion, cuit, email, logoUrl);
}
