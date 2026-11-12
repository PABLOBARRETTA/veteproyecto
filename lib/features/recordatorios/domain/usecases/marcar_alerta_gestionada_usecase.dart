import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/repositories/i_recordatorios_repository.dart';

class MarcarAlertaGestionadaUseCase {
  final IRecordatoriosRepository _repository;

  const MarcarAlertaGestionadaUseCase(this._repository);

  Future<void> call(Alerta alerta, {DateTime? enviadoEn}) {
    return _repository.marcarEnviada(alerta.clave, enviadoEn: enviadoEn);
  }
}
