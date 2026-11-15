import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/mascotas/data/datasources/propietarios_dao.dart';
import 'package:veteproyecto/features/mascotas/data/repositories/propietarios_repository_impl.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/models/visita_cliente.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/create_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/delete_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/get_historial_visitas_cliente_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/get_propietarios_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/list_propietarios_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/propietarios_query.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/reactivate_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/update_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';

final propietariosDaoProvider =
    Provider<PropietariosDao>((ref) => PropietariosDao());

final propietariosRepositoryProvider = Provider<PropietariosRepositoryImpl>(
  (ref) => PropietariosRepositoryImpl(ref.read(propietariosDaoProvider)),
);

final getPropietariosUseCaseProvider = Provider<GetPropietariosUseCase>(
  (ref) => GetPropietariosUseCase(ref.read(propietariosRepositoryProvider)),
);

final createPropietarioUseCaseProvider = Provider<CreatePropietarioUseCase>(
  (ref) => CreatePropietarioUseCase(ref.read(propietariosRepositoryProvider)),
);

final deletePropietarioUseCaseProvider = Provider<DeletePropietarioUseCase>(
  (ref) => DeletePropietarioUseCase(ref.read(propietariosRepositoryProvider)),
);

final updatePropietarioUseCaseProvider = Provider<UpdatePropietarioUseCase>(
  (ref) => UpdatePropietarioUseCase(ref.read(propietariosRepositoryProvider)),
);

final reactivatePropietarioUseCaseProvider =
    Provider<ReactivatePropietarioUseCase>(
  (ref) =>
      ReactivatePropietarioUseCase(ref.read(propietariosRepositoryProvider)),
);

final listPropietariosUseCaseProvider = Provider<ListPropietariosUseCase>(
  (ref) => ListPropietariosUseCase(ref.read(propietariosRepositoryProvider)),
);

final propietariosListProvider = FutureProvider<List<Propietario>>((ref) {
  return ref.read(getPropietariosUseCaseProvider).call();
});

/// Listado paginado con búsqueda y filtro de inactivos (REQ-005/006/007).
final propietariosPagedProvider =
    FutureProvider.autoDispose.family<PagedPropietarios, PropietariosQuery>(
  (ref, query) {
    return ref.read(listPropietariosUseCaseProvider).call(query);
  },
);

/// Provider for getting a single propietario by ID
/// Used in PropietarioDetailPage to display propietario details
final getPropietarioByIdProvider =
    FutureProvider.family<Propietario?, String>((ref, id) {
  return ref.read(propietariosRepositoryProvider).getById(id);
});

/// Caso de uso que agrega los turnos y consultas de todas las mascotas del
/// cliente en un historial normalizado y ordenado (REQ-050/051/052).
final getHistorialVisitasClienteUseCaseProvider =
    Provider<GetHistorialVisitasClienteUseCase>(
  (ref) => GetHistorialVisitasClienteUseCase(
    ref.read(mascotasRepositoryProvider),
    ref.read(turnosRepositoryProvider),
    ref.read(consultasRepositoryProvider),
  ),
);

/// Historial de visitas por cliente. Los estados de carga, error y vacío se
/// resuelven en la UI a partir del [AsyncValue] (REQ-053).
final historialVisitasClienteProvider = FutureProvider.autoDispose
    .family<List<VisitaCliente>, String>((ref, propietarioId) {
  return ref
      .read(getHistorialVisitasClienteUseCaseProvider)
      .call(propietarioId);
});

/// Invalida los providers afectados por una mutación de propietario (REQ-008).
///
/// Recibe la función `invalidate` del `WidgetRef` o `ProviderContainer` para
/// mantener la lógica pura y testeable.
void invalidatePropietariosProviders(
  void Function(ProviderOrFamily provider) invalidate, {
  String? propietarioId,
}) {
  invalidate(propietariosListProvider);
  invalidate(propietariosPagedProvider);
  if (propietarioId != null) {
    invalidate(getPropietarioByIdProvider(propietarioId));
  }
}
