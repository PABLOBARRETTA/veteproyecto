import 'package:hive/hive.dart';

import '../../data/models/recordatorio_envio_collection.dart';
import '../../domain/entities/configuracion_recordatorios.dart';

/// DAO de recordatorios sobre una única caja `Box<Map>('recordatorios')`.
///
/// Usa claves namespaced (04-design.md, ADR de persistencia):
/// - `config`: configuración de anticipaciones y flags.
/// - `enviado:{clave}`: log anti-duplicado de alertas gestionadas.
class RecordatoriosDao {
  static const String _configKey = 'config';
  static const String _enviadoPrefix = 'enviado:';

  final Box<Map> _box;

  RecordatoriosDao(this._box);

  /// Devuelve la configuración persistida o `null` si todavía no existe.
  ConfiguracionRecordatorios? getConfig() {
    final map = _box.get(_configKey);
    if (map == null) return null;

    return ConfiguracionRecordatorios(
      anticipacionTurnosHoras:
          map['anticipacionTurnosHoras'] as int? ??
              ConfiguracionRecordatorios.anticipacionTurnosHorasDefault,
      anticipacionSanitariasDias:
          map['anticipacionSanitariasDias'] as int? ??
              ConfiguracionRecordatorios.anticipacionSanitariasDiasDefault,
      turnosActivos: map['turnosActivos'] as bool? ?? true,
      sanitariasActivas: map['sanitariasActivas'] as bool? ?? true,
    );
  }

  /// Inserta o actualiza la configuración bajo la clave `config`.
  Future<void> upsertConfig(ConfiguracionRecordatorios config) async {
    await _box.put(_configKey, {
      'anticipacionTurnosHoras': config.anticipacionTurnosHoras,
      'anticipacionSanitariasDias': config.anticipacionSanitariasDias,
      'turnosActivos': config.turnosActivos,
      'sanitariasActivas': config.sanitariasActivas,
    });
  }

  /// Devuelve el conjunto de claves de negocio ya gestionadas.
  Set<String> getEnviados() {
    final claves = <String>{};
    for (final key in _box.keys) {
      if (key is String && key.startsWith(_enviadoPrefix)) {
        claves.add(key.substring(_enviadoPrefix.length));
      }
    }
    return claves;
  }

  /// Inserta o actualiza el registro de envío de una alerta.
  Future<void> upsert(RecordatorioEnvioCollection registro) async {
    await _box.put(
      '$_enviadoPrefix${registro.clave}',
      registro.toMap(),
    );
  }
}
