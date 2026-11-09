import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/features/mascotas/data/datasources/propietarios_dao.dart';
import 'package:veteproyecto/features/mascotas/data/repositories/propietarios_repository_impl.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/create_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/delete_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/get_propietarios_usecase.dart';

final propietariosDaoProvider = Provider<PropietariosDao>((ref) => PropietariosDao());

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

final propietariosListProvider = FutureProvider<List<Propietario>>((ref) {
  return ref.read(getPropietariosUseCaseProvider).call();
});

/// Provider for getting a single propietario by ID
/// Used in PropietarioDetailPage to display propietario details
final getPropietarioByIdProvider =
    FutureProvider.family<Propietario?, String>((ref, id) {
  return ref.read(propietariosRepositoryProvider).getById(id);
});