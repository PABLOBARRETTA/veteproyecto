import '../../data/models/recordatorio_envio_collection.dart';
import '../../domain/entities/configuracion_recordatorios.dart';
import '../../domain/repositories/i_recordatorios_repository.dart';
import '../persistence/recordatorios_dao.dart';

/// Implementación de [IRecordatoriosRepository] sobre [RecordatoriosDao].
///
/// Reglas de configuración (04-design.md):
/// - Sin configuración persistida o inválida → defaults (48 h / 30 días).
/// - Guardar una configuración inválida conserva la anterior sin escribir.
class RecordatoriosRepositoryImpl implements IRecordatoriosRepository {
  final RecordatoriosDao _dao;

  RecordatoriosRepositoryImpl(this._dao);

  @override
  Future<ConfiguracionRecordatorios> getConfiguracion() async {
    final guardada = _dao.getConfig();
    if (guardada == null || !guardada.esValida) {
      return ConfiguracionRecordatorios.porDefecto;
    }
    return guardada;
  }

  @override
  Future<void> guardarConfiguracion(
    ConfiguracionRecordatorios configuracion,
  ) async {
    if (!configuracion.esValida) return;
    await _dao.upsertConfig(configuracion);
  }

  @override
  Future<Set<String>> getClavesEnviadas() async => _dao.getEnviados();

  @override
  Future<void> marcarEnviada(String clave, {DateTime? enviadoEn}) async {
    await _dao.upsert(
      RecordatorioEnvioCollection(
        clave: clave,
        enviadoEn: enviadoEn ?? DateTime.now(),
      ),
    );
  }
}
