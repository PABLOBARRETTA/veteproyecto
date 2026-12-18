import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../caja/application/providers/caja_provider.dart';
import '../../domain/entities/orden_de_cobro.dart';
import '../../domain/repositories/i_ordenes_cobro_repository.dart';
import '../../domain/usecases/registrar_comprobante_fiscal_orden_usecase.dart';
import '../../domain/usecases/registrar_cobro_usecase.dart';
import '../../infrastructure/repositories/ordenes_cobro_repository_supabase_impl.dart';

final ordenesCobroRepositoryProvider = Provider<IOrdenesCobroRepository>((ref) {
  return OrdenesCobroRepositorySupabaseImpl(
    supabase: ref.watch(supabaseClientProvider),
  );
});

final registrarCobroUseCaseProvider = Provider<RegistrarCobroUseCase>((ref) {
  return RegistrarCobroUseCase(
    ref.watch(ordenesCobroRepositoryProvider),
    ref.watch(movimientosCajaRepositoryProvider),
    ref.watch(sesionesCajaRepositoryProvider),
  );
});

final registrarComprobanteFiscalOrdenUseCaseProvider =
    Provider<RegistrarComprobanteFiscalOrdenUseCase>((ref) {
  return RegistrarComprobanteFiscalOrdenUseCase(
    ref.watch(ordenesCobroRepositoryProvider),
  );
});

final ordenCobroByIdProvider =
    FutureProvider.autoDispose.family<OrdenDeCobro?, String>((ref, id) {
  return ref.watch(ordenesCobroRepositoryProvider).getById(id);
});

final ordenesCobroByPropietarioProvider = FutureProvider.autoDispose
    .family<List<OrdenDeCobro>, String>((ref, propietarioId) {
  return ref
      .watch(ordenesCobroRepositoryProvider)
      .getByPropietario(propietarioId);
});

final ordenesCobroByConsultaProvider = FutureProvider.autoDispose
    .family<List<OrdenDeCobro>, String>((ref, consultaId) {
  return ref.watch(ordenesCobroRepositoryProvider).getByConsulta(consultaId);
});

final ordenesCobroByTurnoProvider = FutureProvider.autoDispose
    .family<List<OrdenDeCobro>, String>((ref, turnoId) {
  return ref.watch(ordenesCobroRepositoryProvider).getByTurno(turnoId);
});

/// Recibos (órdenes de cobro) más recientes, usados por la vista de
/// comprobantes para listar e imprimir.
final ordenesCobroRecientesProvider =
    FutureProvider.autoDispose<List<OrdenDeCobro>>((ref) {
  return ref.watch(ordenesCobroRepositoryProvider).getRecientes();
});
