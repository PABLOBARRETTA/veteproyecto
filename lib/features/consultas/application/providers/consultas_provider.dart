import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/providers/supabase_provider.dart';
import 'package:veteproyecto/core/services/storage_monitor.dart';
import 'package:veteproyecto/features/consultas/application/state/consulta_form_notifier.dart';
import 'package:veteproyecto/features/consultas/application/state/historia_clinica_notifier.dart';
import 'package:veteproyecto/features/consultas/application/state/vacunacion_notifier.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/models/dosis_vacuna.dart';
import 'package:veteproyecto/features/consultas/domain/repositories/i_consultas_repository.dart';
import 'package:veteproyecto/features/consultas/infrastructure/repositories/consultas_repository_impl.dart';
import 'package:veteproyecto/features/consultas/presentation/services/historia_clinica_pdf_service.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';

/// Se re-exporta para no romper los tests y páginas que importaban el provider
/// desde este archivo antes de moverlo a `core/providers`.
export 'package:veteproyecto/core/providers/supabase_provider.dart'
    show supabaseClientProvider;

/// Provider for StorageMonitor instance
final storageMonitorProvider = Provider<StorageMonitor>((ref) {
  return StorageMonitor(readCurrentSize: () async => 0);
});

/// Provider for ConsultasRepository with all dependencies injected
final consultasRepositoryProvider = Provider<IConsultasRepository>((ref) {
  final storageMonitor = ref.watch(storageMonitorProvider);
  final supabase = ref.watch(supabaseClientProvider);
  final mascotasRepository = ref.watch(mascotasRepositoryProvider);

  return ConsultasRepositoryImpl(
    storageMonitor,
    mascotasRepository: mascotasRepository,
    supabase: supabase,
  );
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

/// Exportación de la historia clínica a PDF (REQ-025). Injectable para tests.
final historiaClinicaPdfServiceProvider = Provider<HistoriaClinicaPdfService>(
  (ref) => HistoriaClinicaPdfService(),
);
