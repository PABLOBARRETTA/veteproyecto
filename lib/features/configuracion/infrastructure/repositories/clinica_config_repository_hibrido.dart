import '../../domain/entities/clinica_config.dart';
import '../../domain/repositories/i_clinica_config_repository.dart';

/// Repositorio que combina Supabase (fuente de verdad) con el espejo local.
///
/// - Lectura: intenta el remoto y actualiza el caché local; si el remoto falla
///   (sin red, tabla aún sin migrar) devuelve el último valor local o los
///   defaults.
/// - Escritura: exige que el remoto confirme y recién entonces actualiza el
///   caché. Si el remoto falla, la excepción sube a la UI y no se diverge del
///   estado remoto.
class ClinicaConfigRepositoryHibrido implements IClinicaConfigRepository {
  final IClinicaConfigRepository _remoto;
  final IClinicaConfigRepository _local;

  ClinicaConfigRepositoryHibrido({
    required IClinicaConfigRepository remoto,
    required IClinicaConfigRepository local,
  })  : _remoto = remoto,
        _local = local;

  @override
  Future<ClinicaConfig> getConfig() async {
    try {
      final config = await _remoto.getConfig();
      await _guardarLocal(config);
      return config;
    } catch (_) {
      try {
        return await _local.getConfig();
      } catch (_) {
        return ClinicaConfig.porDefecto;
      }
    }
  }

  @override
  Future<void> guardarConfig(ClinicaConfig config) async {
    if (!config.esValida) return;
    await _remoto.guardarConfig(config);
    await _guardarLocal(config);
  }

  Future<void> _guardarLocal(ClinicaConfig config) async {
    try {
      await _local.guardarConfig(config);
    } catch (_) {
      // El caché es best-effort: no debe romper la operación principal.
    }
  }
}
