import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../domain/entities/arqueo_caja.dart';
import '../../domain/entities/movimiento_caja.dart';
import '../../domain/entities/sesion_caja.dart';
import '../../domain/repositories/i_movimientos_caja_repository.dart';
import '../../domain/repositories/i_sesiones_caja_repository.dart';
import '../../domain/usecases/abrir_sesion_caja_usecase.dart';
import '../../domain/usecases/cerrar_sesion_caja_usecase.dart';
import '../../domain/usecases/registrar_movimiento_caja_usecase.dart';
import '../../infrastructure/repositories/movimientos_caja_repository_supabase_impl.dart';
import '../../infrastructure/repositories/sesiones_caja_repository_supabase_impl.dart';

final sesionesCajaRepositoryProvider = Provider<ISesionesCajaRepository>((ref) {
  return SesionesCajaRepositorySupabaseImpl(
    supabase: ref.watch(supabaseClientProvider),
  );
});

final movimientosCajaRepositoryProvider =
    Provider<IMovimientosCajaRepository>((ref) {
  return MovimientosCajaRepositorySupabaseImpl(
    supabase: ref.watch(supabaseClientProvider),
  );
});

final abrirSesionCajaUseCaseProvider = Provider<AbrirSesionCajaUseCase>((ref) {
  return AbrirSesionCajaUseCase(ref.watch(sesionesCajaRepositoryProvider));
});

final cerrarSesionCajaUseCaseProvider = Provider<CerrarSesionCajaUseCase>((ref) {
  return CerrarSesionCajaUseCase(
    ref.watch(sesionesCajaRepositoryProvider),
    ref.watch(movimientosCajaRepositoryProvider),
  );
});

final registrarMovimientoCajaUseCaseProvider =
    Provider<RegistrarMovimientoCajaUseCase>((ref) {
  return RegistrarMovimientoCajaUseCase(
    ref.watch(movimientosCajaRepositoryProvider),
    ref.watch(sesionesCajaRepositoryProvider),
  );
});

final sesionCajaActivaProvider =
    FutureProvider.autoDispose<SesionCaja?>((ref) {
  return ref.watch(sesionesCajaRepositoryProvider).getActiva();
});

final historialSesionesCajaProvider =
    FutureProvider.autoDispose<List<SesionCaja>>((ref) {
  return ref.watch(sesionesCajaRepositoryProvider).getHistorial();
});

final movimientosSesionProvider = FutureProvider.autoDispose
    .family<List<MovimientoCaja>, String>((ref, sesionCajaId) {
  return ref
      .watch(movimientosCajaRepositoryProvider)
      .getBySesion(sesionCajaId);
});

/// Arqueo de la sesión abierta, calculado desde sus movimientos.
final arqueoSesionActivaProvider =
    FutureProvider.autoDispose<ArqueoCaja?>((ref) async {
  final sesion = await ref.watch(sesionCajaActivaProvider.future);
  final sesionId = sesion?.id;
  if (sesion == null || sesionId == null) return null;
  final movimientos =
      await ref.watch(movimientosSesionProvider(sesionId).future);
  return ArqueoCaja.calcular(sesion: sesion, movimientos: movimientos);
});
