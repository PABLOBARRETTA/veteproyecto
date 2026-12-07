import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../usuarios/application/providers/usuarios_provider.dart';
import '../../domain/entities/medicamento.dart';
import '../../domain/repositories/i_medicamentos_repository.dart';
import '../../domain/repositories/i_ventas_repository.dart';
import '../../domain/usecases/crear_venta_usecase.dart';
import '../../infrastructure/repositories/medicamentos_repository_supabase_impl.dart';
import '../../infrastructure/repositories/ventas_repository_supabase_impl.dart';

final medicamentosRepositoryProvider = Provider<IMedicamentosRepository>((ref) {
  return MedicamentosRepositorySupabaseImpl(
    supabase: ref.watch(supabaseClientProvider),
  );
});

final ventasRepositoryProvider = Provider<IVentasRepository>((ref) {
  return VentasRepositorySupabaseImpl(
    supabase: ref.watch(supabaseClientProvider),
  );
});

final crearVentaUseCaseProvider = Provider<CrearVentaUseCase>((ref) {
  return CrearVentaUseCase(
    ref.read(ventasRepositoryProvider),
    ref.read(usuariosRepositoryProvider),
  );
});

final medicamentosActivosProvider =
    FutureProvider.autoDispose<List<Medicamento>>((ref) {
  return ref.watch(medicamentosRepositoryProvider).getAllActivos();
});

final medicamentosTodosProvider =
    FutureProvider.autoDispose<List<Medicamento>>((ref) {
  return ref.watch(medicamentosRepositoryProvider).getAll();
});
