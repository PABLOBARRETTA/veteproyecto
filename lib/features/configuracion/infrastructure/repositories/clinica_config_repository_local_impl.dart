import '../../domain/entities/clinica_config.dart';
import '../../domain/repositories/i_clinica_config_repository.dart';
import '../persistence/clinica_config_dao.dart';

/// Implementación local (Hive) de [IClinicaConfigRepository].
///
/// Se usa como espejo/caché de la configuración remota y como alternativa
/// cuando la app trabaja sin conectividad.
class ClinicaConfigRepositoryLocalImpl implements IClinicaConfigRepository {
  final ClinicaConfigDao _dao;

  ClinicaConfigRepositoryLocalImpl(this._dao);

  @override
  Future<ClinicaConfig> getConfig() async {
    return _dao.getConfig() ?? ClinicaConfig.porDefecto;
  }

  @override
  Future<void> guardarConfig(ClinicaConfig config) async {
    if (!config.esValida) return;
    await _dao.upsertConfig(config);
  }
}
