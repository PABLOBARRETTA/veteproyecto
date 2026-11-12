import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';

abstract class IRecordatoriosRepository {
  Future<ConfiguracionRecordatorios> getConfiguracion();

  Future<void> guardarConfiguracion(ConfiguracionRecordatorios configuracion);

  Future<Set<String>> getClavesEnviadas();

  Future<void> marcarEnviada(String clave, {DateTime? enviadoEn});
}
