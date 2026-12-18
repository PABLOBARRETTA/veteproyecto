import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/providers/supabase_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/turnos/application/models/promocion_propuesta.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/calcular_promociones_disponibles_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/cancel_lista_espera_entry_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/cancel_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/confirm_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/create_lista_espera_entry_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/create_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/create_veterinario_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/deactivate_veterinario_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/get_promotable_lista_espera_entries_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/get_turnos_by_rango_fecha_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/mark_turno_atendido_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/mark_turno_ausente_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/promote_lista_espera_entry_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/reschedule_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/update_lista_espera_entry_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/update_veterinario_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart';
import 'package:veteproyecto/features/turnos/infrastructure/repositories/lista_espera_repository_supabase_impl.dart';
import 'package:veteproyecto/features/turnos/infrastructure/repositories/turnos_repository_supabase_impl.dart';
import 'package:veteproyecto/features/turnos/infrastructure/repositories/veterinarios_repository_supabase_impl.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';

// Providers de repositorio: la persistencia de turnos, veterinarios y lista
// de espera vive en Supabase.
final turnosRepositoryProvider = Provider<ITurnosRepository>((ref) {
  return TurnosRepositorySupabaseImpl(
    supabase: ref.watch(supabaseClientProvider),
  );
});

final veterinariosRepositoryProvider = Provider<IVeterinariosRepository>((ref) {
  return VeterinariosRepositorySupabaseImpl(
    supabase: ref.watch(supabaseClientProvider),
  );
});

final listaEsperaRepositoryProvider = Provider<IListaEsperaRepository>((ref) {
  return ListaEsperaRepositorySupabaseImpl(
    supabase: ref.watch(supabaseClientProvider),
  );
});

// Providers de casos de uso.
final createTurnoUseCaseProvider = Provider<CreateTurnoUseCase>((ref) {
  return CreateTurnoUseCase(
    ref.watch(turnosRepositoryProvider),
    ref.watch(veterinariosRepositoryProvider),
    ref.watch(mascotasRepositoryProvider),
    ValidateTurnoOverlapUseCase(),
  );
});

final createListaEsperaEntryUseCaseProvider =
    Provider<CreateListaEsperaEntryUseCase>((ref) {
  return CreateListaEsperaEntryUseCase(
    ref.watch(listaEsperaRepositoryProvider),
    ref.watch(mascotasRepositoryProvider),
    ref.watch(veterinariosRepositoryProvider),
  );
});

final cancelListaEsperaEntryUseCaseProvider =
    Provider<CancelListaEsperaEntryUseCase>((ref) {
  return CancelListaEsperaEntryUseCase(
    ref.watch(listaEsperaRepositoryProvider),
  );
});

final updateListaEsperaEntryUseCaseProvider =
    Provider<UpdateListaEsperaEntryUseCase>((ref) {
  return UpdateListaEsperaEntryUseCase(
    ref.watch(listaEsperaRepositoryProvider),
    ref.watch(mascotasRepositoryProvider),
    ref.watch(veterinariosRepositoryProvider),
  );
});

final listaEsperaCandidatosProvider =
    FutureProvider.autoDispose<List<ListaEsperaEntry>>((ref) async {
  return ref.watch(listaEsperaRepositoryProvider).getCandidatos();
});

final rescheduleTurnoUseCaseProvider = Provider<RescheduleTurnoUseCase>((ref) {
  return RescheduleTurnoUseCase(
    ref.watch(turnosRepositoryProvider),
    ValidateTurnoOverlapUseCase(),
  );
});

final cancelTurnoUseCaseProvider = Provider<CancelTurnoUseCase>((ref) {
  return CancelTurnoUseCase(ref.watch(turnosRepositoryProvider));
});

final confirmTurnoUseCaseProvider = Provider<ConfirmTurnoUseCase>((ref) {
  return ConfirmTurnoUseCase(ref.watch(turnosRepositoryProvider));
});

final markTurnoAtendidoUseCaseProvider =
    Provider<MarkTurnoAtendidoUseCase>((ref) {
  return MarkTurnoAtendidoUseCase(ref.watch(turnosRepositoryProvider));
});

final markTurnoAusenteUseCaseProvider = Provider<MarkTurnoAusenteUseCase>((ref) {
  return MarkTurnoAusenteUseCase(ref.watch(turnosRepositoryProvider));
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

final createVeterinarioUseCaseProvider = Provider<CreateVeterinarioUseCase>((ref) {
  return CreateVeterinarioUseCase(ref.watch(veterinariosRepositoryProvider));
});

final updateVeterinarioUseCaseProvider = Provider<UpdateVeterinarioUseCase>((ref) {
  return UpdateVeterinarioUseCase(ref.watch(veterinariosRepositoryProvider));
});

final deactivateVeterinarioUseCaseProvider =
    Provider<DeactivateVeterinarioUseCase>((ref) {
  return DeactivateVeterinarioUseCase(
    ref.watch(veterinariosRepositoryProvider),
  );
});

// Providers de consulta.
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

/// Veterinarios activos derivados de los usuarios con rol Veterinario,
/// mapeados a su perfil profesional en `veterinarios` (por `usuario_id`).
///
/// Es la fuente única para el dropdown de la Agenda y de los formularios de
/// turno/lista de espera: el alta de un veterinario se hace creando o
/// actualizando un Usuario con rol `veterinario` (que auto-aprovisiona el
/// perfil). Los usuarios sin perfil vinculado se omiten.
final veterinariosActivosDesdeUsuariosProvider =
    FutureProvider.autoDispose<List<Veterinario>>((ref) async {
  final usuarios = await ref.watch(usuariosListProvider(null).future);
  final perfiles = await ref
      .watch(veterinariosRepositoryProvider)
      .getAll(soloActivos: false);

  final perfilPorUsuario = <String, Veterinario>{
    for (final perfil in perfiles)
      if (perfil.usuarioId != null) perfil.usuarioId!: perfil,
  };

  final resultado = <Veterinario>[];
  for (final usuario in usuarios) {
    if (usuario.rol != RolUsuario.veterinario || !usuario.activo) continue;
    final perfil = perfilPorUsuario[usuario.id];
    if (perfil == null || !perfil.activo) continue;
    resultado.add(perfil);
  }
  return resultado;
});

final veterinariosListProvider =
    FutureProvider.autoDispose<List<Veterinario>>((ref) async {
  final repository = ref.watch(veterinariosRepositoryProvider);
  return repository.getAll(soloActivos: false);
});

final veterinarioActualProvider =
    FutureProvider.autoDispose<Veterinario?>((ref) async {
  final usuario = ref.watch(usuarioActualProvider);
  if (usuario == null) return null;

  final veterinarios = await ref.watch(veterinariosListProvider.future);
  for (final veterinario in veterinarios) {
    if (veterinario.usuarioId == usuario.id) return veterinario;
  }
  return null;
});

void invalidateVeterinariosProviders(
  void Function(ProviderOrFamily) invalidate, {
  String? veterinarioId,
}) {
  invalidate(veterinariosListProvider);
  invalidate(veterinariosActivosProvider);
  invalidate(veterinariosActivosDesdeUsuariosProvider);
  invalidate(veterinarioByIdProvider);
  if (veterinarioId != null) {
    invalidate(veterinarioByIdProvider(veterinarioId));
  }
}

// Providers de estado de UI.
final selectedVeterinarioIdProvider = StateProvider<String?>((ref) => null);
final selectedDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

/// Reloj inyectable: permite fijar "ahora" en tests (evita acoplar la
/// detección de huecos liberados al reloj real de la máquina que corre los
/// tests, que puede estar muy lejos de fechas fijas usadas en fixtures).
final relojProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Intervalo de sondeo (polling) para detectar huecos liberados desde
/// cualquier dispositivo. Supabase Realtime (WebSocket) no es simulable con
/// la infraestructura de tests actual (solo mockea HTTP), por eso se usa
/// polling: mismo resultado práctico, con unos segundos de demora en vez de
/// instantáneo, pero 100% testeable.
final promocionesPollingIntervalProvider =
    Provider<Duration>((ref) => const Duration(seconds: 8));

/// Huecos liberados con candidatos disponibles para promover, recalculado
/// periódicamente a partir de `turnos` y `lista_espera`, visible en
/// cualquier dispositivo que tenga la Agenda abierta — reemplaza el antiguo
/// `promocionPropuestaProvider` efímero que solo lo veía quien cancelaba.
final promocionesDisponiblesProvider =
    StreamProvider.autoDispose<List<PromocionPropuesta>>((ref) async* {
  final turnosRepository = ref.watch(turnosRepositoryProvider);
  final listaEsperaRepository = ref.watch(listaEsperaRepositoryProvider);
  final intervalo = ref.watch(promocionesPollingIntervalProvider);
  final reloj = ref.watch(relojProvider);
  const calcular = CalcularPromocionesDisponiblesUseCase();

  Future<List<PromocionPropuesta>> consultar() async {
    final ahora = reloj();
    final turnos = await turnosRepository.getTurnosByRangoFecha(
      ahora.subtract(const Duration(days: 1)),
      ahora.add(const Duration(days: 60)),
    );
    final candidatos = await listaEsperaRepository.getCandidatos();
    return calcular(turnos: turnos, candidatos: candidatos, now: ahora);
  }

  yield await consultar();
  yield* Stream.periodic(intervalo).asyncMap((_) => consultar());
});
