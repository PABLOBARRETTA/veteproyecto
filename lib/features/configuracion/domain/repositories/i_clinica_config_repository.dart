import '../entities/clinica_config.dart';

/// Persistencia de la configuración institucional de la clínica.
abstract class IClinicaConfigRepository {
  /// Devuelve la configuración guardada o [ClinicaConfig.porDefecto] si no
  /// existe todavía.
  Future<ClinicaConfig> getConfig();

  /// Persiste la configuración. Una configuración inválida no se guarda.
  Future<void> guardarConfig(ClinicaConfig config);
}
