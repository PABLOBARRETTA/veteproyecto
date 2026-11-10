import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/turnos/application/models/promocion_propuesta.dart';
import 'package:veteproyecto/features/turnos/data/models/lista_espera_entry_collection.dart';
import 'package:veteproyecto/features/turnos/data/models/turno_collection.dart';
import 'package:veteproyecto/features/turnos/data/models/veterinario_collection.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/cancel_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/confirm_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/create_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/get_promotable_lista_espera_entries_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/get_turnos_by_rango_fecha_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/mark_turno_ausente_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/mark_turno_atendido_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/promote_lista_espera_entry_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/reschedule_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart';
import 'package:veteproyecto/features/turnos/infrastructure/persistence/lista_espera_dao.dart';
import 'package:veteproyecto/features/turnos/infrastructure/persistence/turnos_dao.dart';
import 'package:veteproyecto/features/turnos/infrastructure/persistence/veterinarios_dao.dart';
import 'package:veteproyecto/features/turnos/infrastructure/repositories/lista_espera_repository_impl.dart';
import 'package:veteproyecto/features/turnos/infrastructure/repositories/turnos_repository_impl.dart';
import 'package:veteproyecto/features/turnos/infrastructure/repositories/veterinarios_repository_impl.dart';

// Providers de DAO: las cajas ya están abiertas por openHiveDatabase() en el arranque.
final turnosDaoProvider = Provider<TurnosDao>((ref) {
  final box = Hive.box<TurnoCollection>('turnos');
  return TurnosDao(box);
});

final veterinariosDaoProvider = Provider<VeterinariosDao>((ref) {
  final box = Hive.box<VeterinarioCollection>('veterinarios');
  return VeterinariosDao(box);
});

final listaEsperaDaoProvider = Provider<ListaEsperaDao>((ref) {
  final box = Hive.box<ListaEsperaEntryCollection>('lista_espera');
  return ListaEsperaDao(box);
});

// Providers de repositorio.
final turnosRepositoryProvider = Provider<ITurnosRepository>((ref) {
  final dao = ref.watch(turnosDaoProvider);
  return TurnosRepositoryImpl(dao, ValidateTurnoOverlapUseCase());
});

final veterinariosRepositoryProvider = Provider<IVeterinariosRepository>((ref) {
  final dao = ref.watch(veterinariosDaoProvider);
  return VeterinariosRepositoryImpl(dao);
});

final listaEsperaRepositoryProvider = Provider<IListaEsperaRepository>((ref) {
  final dao = ref.watch(listaEsperaDaoProvider);
  return ListaEsperaRepositoryImpl(dao);
});

// Providers de casos de uso (Batch 3, sub-ramas 15-19).
final createTurnoUseCaseProvider = Provider<CreateTurnoUseCase>((ref) {
  return CreateTurnoUseCase(
    ref.watch(turnosRepositoryProvider),
    ref.watch(veterinariosRepositoryProvider),
    ref.watch(mascotasRepositoryProvider),
    ValidateTurnoOverlapUseCase(),
  );
});

final rescheduleTurnoUseCaseProvider = Provider<RescheduleTurnoUseCase>((ref) {
  return RescheduleTurnoUseCase(
    ref.watch(turnosRepositoryProvider),
    ValidateTurnoOverlapUseCase(),
  );
});

final cancelTurnoUseCaseProvider = Provider<CancelTurnoUseCase>((ref) {
  return CancelTurnoUseCase(
    ref.watch(turnosRepositoryProvider),
    ref.watch(listaEsperaRepositoryProvider),
  );
});

final confirmTurnoUseCaseProvider = Provider<ConfirmTurnoUseCase>((ref) {
  return ConfirmTurnoUseCase(ref.watch(turnosRepositoryProvider));
});

final markTurnoAtendidoUseCaseProvider =
    Provider<MarkTurnoAtendidoUseCase>((ref) {
  return MarkTurnoAtendidoUseCase(ref.watch(turnosRepositoryProvider));
});

final markTurnoAusenteUseCaseProvider = Provider<MarkTurnoAusenteUseCase>((ref) {
  return MarkTurnoAusenteUseCase(
    ref.watch(turnosRepositoryProvider),
    ref.watch(listaEsperaRepositoryProvider),
  );
});

final promoteListaEsperaEntryUseCaseProvider =
    Provider<PromoteListaEsperaEntryUseCase>((ref) {
  return PromoteListaEsperaEntryUseCase(
    ref.watch(listaEsperaRepositoryProvider),
    ref.watch(turnosRepositoryProvider),
    ValidateTurnoOverlapUseCase(),
  );
});

final getTurnosByRangoFechaUseCaseProvider =
    Provider<GetTurnosByRangoFechaUseCase>((ref) {
  return GetTurnosByRangoFechaUseCase(ref.watch(turnosRepositoryProvider));
});

final getPromotableListaEsperaEntriesUseCaseProvider =
    Provider<GetPromotableListaEsperaEntriesUseCase>((ref) {
  return GetPromotableListaEsperaEntriesUseCase(
    ref.watch(listaEsperaRepositoryProvider),
  );
});

// Providers de consulta (04-design.md §9).
final turnosByRangoFechaProvider = FutureProvider.autoDispose
    .family<List<Turno>, ({DateTime inicio, DateTime fin})>((ref, rango) async {
  final useCase = ref.watch(getTurnosByRangoFechaUseCaseProvider);
  return useCase.call(rango.inicio, rango.fin);
});

final turnoByIdProvider =
    FutureProvider.autoDispose.family<Turno?, String>((ref, id) async {
  return ref.watch(turnosRepositoryProvider).getById(id);
});

final veterinarioByIdProvider = FutureProvider.autoDispose
    .family<Veterinario?, String>((ref, id) async {
  return ref.watch(veterinariosRepositoryProvider).getById(id);
});

/// Invalida la consulta de agenda (todas las familias) y, opcionalmente, el
/// detalle de un turno puntual, para reflejar mutaciones de estado sin recarga
/// manual (REQ-008).
void invalidateTurnosProviders(
  void Function(ProviderOrFamily) invalidate, {
  String? turnoId,
}) {
  invalidate(turnosByRangoFechaProvider);
  if (turnoId != null) {
    invalidate(turnoByIdProvider(turnoId));
  }
}

final veterinariosActivosProvider =
    FutureProvider.autoDispose<List<Veterinario>>((ref) async {
  final repository = ref.watch(veterinariosRepositoryProvider);
  return repository.getAll(); // soloActivos: true por default
});

// Providers de estado de UI.
final selectedVeterinarioIdProvider = StateProvider<String?>((ref) => null);
final selectedDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

// Propuesta de promoción activa (04-design.md §6.5/§9, ADR-2): la setea la UI
// al recibir el resultado de una cancelación, y se limpia (`= null`) tras una
// promoción exitosa o al descartarla manualmente. No hay streams ni listeners
// que la confirmen automáticamente (REQ-006/REQ-007).
final promocionPropuestaProvider =
    StateProvider<PromocionPropuesta?>((ref) => null);
