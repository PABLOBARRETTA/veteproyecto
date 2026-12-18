import 'package:hive/hive.dart';

import '../../domain/entities/clinica_config.dart';

/// DAO de la configuración de la clínica sobre la caja `configuracion`.
///
/// Se guarda una única entrada bajo la clave [_configKey]. Es el espejo local
/// que permite leer los datos institucionales aunque Supabase no responda.
class ClinicaConfigDao {
  static const String boxName = 'configuracion';
  static const String _configKey = 'clinica';

  /// Resuelve la caja de forma diferida: si todavía no se abrió (por ejemplo
  /// en tests que no la inicializan) solo falla al usarse, no al construirse.
  final Box<Map> Function() _boxResolver;

  ClinicaConfigDao(this._boxResolver);

  Box<Map> get _box => _boxResolver();

  /// Configuración persistida o `null` si todavía no existe.
  ClinicaConfig? getConfig() {
    final map = _box.get(_configKey);
    if (map == null) return null;

    return ClinicaConfig(
      nombre: map['nombre'] as String? ?? ClinicaConfig.porDefecto.nombre,
      telefono: map['telefono'] as String? ?? ClinicaConfig.porDefecto.telefono,
      direccion: map['direccion'] as String?,
      cuit: map['cuit'] as String?,
      email: map['email'] as String?,
      logoUrl: map['logoUrl'] as String?,
    );
  }

  /// Inserta o actualiza la configuración local.
  Future<void> upsertConfig(ClinicaConfig config) async {
    await _box.put(_configKey, {
      'nombre': config.nombre,
      'telefono': config.telefono,
      'direccion': config.direccion,
      'cuit': config.cuit,
      'email': config.email,
      'logoUrl': config.logoUrl,
    });
  }
}
