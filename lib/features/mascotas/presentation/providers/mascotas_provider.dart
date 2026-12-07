import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/providers/supabase_provider.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/mascotas/infrastructure/repositories/mascotas_repository_supabase_impl.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/create_mascota_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/delete_mascota_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/get_mascota_by_id_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/get_mascotas_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/list_mascotas_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/mascotas_query.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/reactivate_mascota_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/search_mascotas_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/update_mascota_usecase.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

final mascotasRepositoryProvider = Provider<IMascotasRepository>((ref) {
  return MascotasRepositorySupabaseImpl(
    supabase: ref.watch(supabaseClientProvider),
  );
});

final getMascotasUseCaseProvider = Provider<GetMascotasUseCase>(
  (ref) => GetMascotasUseCase(ref.read(mascotasRepositoryProvider)),
);

final createMascotaUseCaseProvider = Provider<CreateMascotaUseCase>(
  (ref) => CreateMascotaUseCase(
    ref.read(mascotasRepositoryProvider),
    ref.read(propietariosRepositoryProvider),
  ),
);

final updateMascotaUseCaseProvider = Provider<UpdateMascotaUseCase>(
  (ref) => UpdateMascotaUseCase(
    ref.read(mascotasRepositoryProvider),
    ref.read(propietariosRepositoryProvider),
  ),
);

final deleteMascotaUseCaseProvider = Provider<DeleteMascotaUseCase>(
  (ref) => DeleteMascotaUseCase(ref.read(mascotasRepositoryProvider)),
);

final reactivateMascotaUseCaseProvider = Provider<ReactivateMascotaUseCase>(
  (ref) => ReactivateMascotaUseCase(ref.read(mascotasRepositoryProvider)),
);

final searchMascotasUseCaseProvider = Provider<SearchMascotasUseCase>(
  (ref) => SearchMascotasUseCase(ref.read(mascotasRepositoryProvider)),
);

final listMascotasUseCaseProvider = Provider<ListMascotasUseCase>(
  (ref) => ListMascotasUseCase(
    ref.read(mascotasRepositoryProvider),
    ref.read(propietariosRepositoryProvider),
  ),
);

/// Listado paginado con búsqueda y filtros (REQ-007/008/010-012).
final mascotasPagedProvider =
    FutureProvider.autoDispose.family<PagedMascotas, MascotasQuery>(
  (ref, query) {
  return ref.read(listMascotasUseCaseProvider).call(query);
});

final mascotasListProvider = FutureProvider<List<Mascota>>((ref) {
  return ref.read(getMascotasUseCaseProvider).call();
});

final mascotasSearchProvider =
    FutureProvider.family<List<Mascota>, String>((ref, query) {
  if (query.isEmpty) return ref.read(getMascotasUseCaseProvider).call();
  return ref.read(searchMascotasUseCaseProvider).call(query);
});

final getMascotaByIdUseCaseProvider = Provider<GetMascotaByIdUseCase>(
  (ref) => GetMascotaByIdUseCase(ref.read(mascotasRepositoryProvider)),
);

final mascotaByIdProvider = FutureProvider.family<Mascota?, String>((ref, id) {
  return ref.read(getMascotaByIdUseCaseProvider).call(id);
});

/// Provider for getting all mascotas (including inactive) by propietarioId
/// Used in PropietarioDetailPage to show complete pet history
final mascotasByPropietarioIdProvider =
    FutureProvider.family<List<Mascota>, String>((ref, propietarioId) {
  return ref.read(mascotasRepositoryProvider).getByPropietarioId(propietarioId);
});