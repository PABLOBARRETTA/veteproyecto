import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:veteproyecto/core/config/arca_config.dart';
import '../../../../core/providers/supabase_provider.dart';
import '../../../usuarios/application/providers/usuarios_provider.dart';
import '../../domain/entities/medicamento.dart';
import '../../domain/repositories/i_arca_comprobante_service.dart';
import '../../domain/repositories/i_medicamentos_repository.dart';
import '../../domain/repositories/i_ventas_repository.dart';
import '../../domain/services/arca_draft_builder.dart';
import '../../domain/usecases/ajustar_precios_por_laboratorio_usecase.dart';
import '../../domain/usecases/crear_venta_usecase.dart';
import '../../infrastructure/repositories/medicamentos_repository_supabase_impl.dart';
import '../../infrastructure/repositories/ventas_repository_supabase_impl.dart';
import '../../infrastructure/services/arca_comprobante_service_http.dart';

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

final ajustarPreciosPorLaboratorioUseCaseProvider =
    Provider<AjustarPreciosPorLaboratorioUseCase>((ref) {
  return AjustarPreciosPorLaboratorioUseCase(
    ref.read(medicamentosRepositoryProvider),
  );
});

final arcaConfigProvider = Provider<ArcaConfig>((ref) {
  return ArcaConfigEnv();
});

final arcaComprobanteServiceProvider = Provider<IArcaComprobanteService>((ref) {
  return ArcaComprobanteServiceHttp(config: ref.watch(arcaConfigProvider));
});

final arcaDraftBuilderProvider = Provider<ArcaDraftBuilder>((ref) {
  return ArcaDraftBuilder(ref.watch(arcaConfigProvider));
});

final medicamentosActivosProvider =
    FutureProvider.autoDispose<List<Medicamento>>((ref) {
  return ref.watch(medicamentosRepositoryProvider).getAllActivos();
});

final medicamentosTodosProvider =
    FutureProvider.autoDispose<List<Medicamento>>((ref) {
  return ref.watch(medicamentosRepositoryProvider).getAll();
});
