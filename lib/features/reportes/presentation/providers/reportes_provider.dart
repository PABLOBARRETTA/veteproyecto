import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_dashboard.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_financiero.dart';
import 'package:veteproyecto/features/reportes/domain/repositories/i_reportes_financieros_repository.dart';
import 'package:veteproyecto/features/reportes/domain/usecases/obtener_resumen_dashboard_usecase.dart';
import 'package:veteproyecto/features/reportes/domain/usecases/obtener_resumen_financiero_usecase.dart';
import 'package:veteproyecto/features/reportes/domain/usecases/obtener_serie_mensual_usecase.dart';
import 'package:veteproyecto/features/reportes/infrastructure/repositories/reportes_financieros_repository_supabase_impl.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';

/// Período vigente del dashboard (REQ-101).
///
/// La UI lo modifica al elegir un preset o un rango personalizado; el
/// dashboard se recalcula automáticamente al cambiar (REQ-109).
final periodoReporteProvider =
    StateProvider<PeriodoReporte>((ref) => PeriodoReporte.mesActual());

/// Bucketing mensual puro, sin dependencias externas.
final obtenerSerieMensualUseCaseProvider =
    Provider<ObtenerSerieMensualUseCase>(
  (ref) => const ObtenerSerieMensualUseCase(),
);

/// Orquestador de lecturas y agregaciones del dashboard.
final obtenerResumenDashboardUseCaseProvider =
    Provider<ObtenerResumenDashboardUseCase>((ref) {
  return ObtenerResumenDashboardUseCase(
    ref.watch(mascotasRepositoryProvider),
    ref.watch(turnosRepositoryProvider),
    ref.watch(consultasRepositoryProvider),
    ref.watch(obtenerSerieMensualUseCaseProvider),
  );
});

/// Resumen del dashboard para el período vigente.
///
/// `autoDispose` descarta el cálculo al salir de `/reportes`, de modo que al
/// volver se relean las fuentes (REQ-109).
final dashboardReportesProvider =
    FutureProvider.autoDispose<ResumenDashboard>((ref) async {
  final periodo = ref.watch(periodoReporteProvider);
  return ref.watch(obtenerResumenDashboardUseCaseProvider).call(periodo);
});

/// Repositorio de lectura de las tablas financieras (caja y cobros).
final reportesFinancierosRepositoryProvider =
    Provider<IReportesFinancierosRepository>((ref) {
  return ReportesFinancierosRepositorySupabaseImpl(
    supabase: ref.watch(supabaseClientProvider),
  );
});

/// Orquestador de las agregaciones financieras del período.
final obtenerResumenFinancieroUseCaseProvider =
    Provider<ObtenerResumenFinancieroUseCase>((ref) {
  return ObtenerResumenFinancieroUseCase(
    ref.watch(reportesFinancierosRepositoryProvider),
  );
});

/// Resumen financiero (ingresos, medios de pago, atenciones y comprobantes).
///
/// Se resuelven los nombres de los profesionales con el índice de usuarios
/// ya cargado en la app; si todavía no está disponible se usa el id como
/// etiqueta.
final dashboardFinancieroProvider =
    FutureProvider.autoDispose<ResumenFinanciero>((ref) async {
  final periodo = ref.watch(periodoReporteProvider);
  final nombres = ref.watch(nombresVeterinariosProvider);
  return ref.watch(obtenerResumenFinancieroUseCaseProvider).call(
        periodo,
        nombresProfesionales: nombres,
      );
});
