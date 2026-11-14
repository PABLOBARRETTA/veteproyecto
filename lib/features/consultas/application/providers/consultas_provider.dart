import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/core/services/storage_monitor.dart';
import 'package:veteproyecto/features/consultas/application/state/consulta_form_notifier.dart';
import 'package:veteproyecto/features/consultas/application/state/historia_clinica_notifier.dart';
import 'package:veteproyecto/features/consultas/application/state/vacunacion_notifier.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';
import 'package:veteproyecto/features/consultas/domain/models/dosis_vacuna.dart';
import 'package:veteproyecto/features/consultas/domain/repositories/i_consultas_repository.dart';
import 'package:veteproyecto/features/consultas/infrastructure/persistence/consultas_dao.dart';
import 'package:veteproyecto/features/consultas/infrastructure/repositories/consultas_repository_impl.dart';
import 'package:veteproyecto/features/consultas/presentation/services/historia_clinica_pdf_service.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';

/// Provider for ConsultasDao instance
final consultasDaoProvider = Provider<ConsultasDao>((ref) {
  final box = Hive.box<Map>('consultas');
  return ConsultasDao(box);
});

/// Provider for StorageMonitor instance
final storageMonitorProvider = Provider<StorageMonitor>((ref) {
  final mascotasDao = ref.watch(mascotasDaoProvider);
  final consultasDao = ref.watch(consultasDaoProvider);
  return StorageMonitor(
    mascotasDao: mascotasDao,
    consultasDao: consultasDao,
  );
});

/// Provider for ConsultasRepository with all dependencies injected
final consultasRepositoryProvider = Provider<IConsultasRepository>((ref) {
  final dao = ref.watch(consultasDaoProvider);
  final mascotasDao = ref.watch(mascotasDaoProvider);
  final storageMonitor = ref.watch(storageMonitorProvider);

  return ConsultasRepositoryImpl(dao, mascotasDao, storageMonitor);
});

final consultasByMascotaProvider =
    FutureProvider.autoDispose.family<List<Consulta>, String>(
  (ref, mascotaId) async {
    final repository = ref.watch(consultasRepositoryProvider);
    return repository.getByMascotaId(mascotaId);
  },
);

final consultaDetailProvider =
    FutureProvider.autoDispose.family<Consulta?, String>(
  (ref, consultaId) async {
    final repository = ref.watch(consultasRepositoryProvider);
    return repository.getById(consultaId);
  },
);

final consultaFormProvider = StateNotifierProvider.autoDispose
    .family<ConsultaFormNotifier, ConsultaFormState, String>(
  (ref, mascotaId) => ConsultaFormNotifier(mascotaId: mascotaId),
);

/// Historia clínica por mascota: paginación + filtros del timeline
/// (REQ-023/024). La página sincroniza los datos observando
/// [consultasByMascotaProvider] y empujándolos al notifier, que preserva
/// filtros y ajusta la página al rango válido.
final historiaClinicaProvider = StateNotifierProvider.autoDispose
    .family<HistoriaClinicaNotifier, HistoriaClinicaState, String>(
  (ref, mascotaId) {
    final cached =
        ref.read(consultasByMascotaProvider(mascotaId)).valueOrNull;
    return HistoriaClinicaNotifier(
      initialConsultas: cached ?? const <Consulta>[],
    );
  },
);

/// Carnet de vacunación por mascota (REQ-040). La vista observa las consultas
/// y la ventana configurada, y empuja los datos al notifier que aplica las
/// reglas puras de dominio (REQ-041/042).
final vacunacionProvider = StateNotifierProvider.autoDispose
    .family<VacunacionNotifier, CarnetVacunacion, String>(
  (ref, mascotaId) {
    final cached =
        ref.read(consultasByMascotaProvider(mascotaId)).valueOrNull;
    return VacunacionNotifier(
      initialConsultas: cached ?? const <Consulta>[],
    );
  },
);

/// Provider that checks storage availability for a set of pending attachments
final storageCheckProvider = FutureProvider.autoDispose
    .family<StorageCheckResult, List<AttachmentFile>>((ref, adjuntos) async {
  final monitor = ref.watch(storageMonitorProvider);
  return monitor.canAddFiles(adjuntos);
});

/// Exportación de la historia clínica a PDF (REQ-025). Injectable para tests.
final historiaClinicaPdfServiceProvider = Provider<HistoriaClinicaPdfService>(
  (ref) => HistoriaClinicaPdfService(),
);
