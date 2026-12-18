import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/presentation/extensions/tipo_evento_x.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_dashboard.dart';
import 'package:veteproyecto/features/reportes/presentation/providers/reportes_provider.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/chart_card.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/consultas_line_chart.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/dashboard_financiero.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/kpi_grid.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/pacientes_bar_chart.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/periodo_selector.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/tipos_evento_bar_chart.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/turnos_estado_pie_chart.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';

/// Dashboard gerencial de solo lectura (REQ-100, REQ-103, REQ-108).
///
/// El selector de período queda fuera del `AsyncValue.when` para seguir siendo
/// usable durante la carga, el vacío y el error. El refresco manual invalida el
/// provider y vuelve a leer las fuentes (REQ-109).
class ReportesPage extends ConsumerWidget {
  const ReportesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resumenAsync = ref.watch(dashboardReportesProvider);
    final financieroAsync = ref.watch(dashboardFinancieroProvider);

    return Scaffold(
      appBar: VeteAppBar(title: 'Reportes'),
      body: Column(
        children: [
          const SizedBox(height: VeteSpacing.sm),
          const PeriodoSelector(),
          const SizedBox(height: VeteSpacing.sm),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(dashboardReportesProvider);
                ref.invalidate(dashboardFinancieroProvider);
                await ref.read(dashboardReportesProvider.future);
              },
              child: resumenAsync.when(
                loading: () => const Center(
                  key: Key('reportes_loading'),
                  child: CircularProgressIndicator(),
                ),
                error: (error, _) => _EstadoError(
                  error: error,
                  onReintentar: () {
                    ref.invalidate(dashboardReportesProvider);
                    ref.invalidate(dashboardFinancieroProvider);
                  },
                ),
                data: (resumen) => ListView(
                  key: const Key('reportes_contenido'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    VeteSpacing.md,
                    0,
                    VeteSpacing.md,
                    VeteSpacing.xl,
                  ),
                  children: [
                    financieroAsync.when(
                      data: (financiero) =>
                          DashboardFinanciero(resumen: financiero),
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const _FinancieroNoDisponible(),
                    ),
                    const SizedBox(height: VeteSpacing.md),
                    Text(
                      'Actividad clínica',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: VeteSpacing.sm),
                    KpiGrid(resumen: resumen),
                    if (resumen.sinActividad)
                      Padding(
                        padding: const EdgeInsets.only(top: VeteSpacing.xl),
                        child: Center(
                          child: Text(
                            'No hay actividad en el período seleccionado',
                            key: const Key('reportes_vacio'),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    _Graficos(resumen: resumen),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FinancieroNoDisponible extends StatelessWidget {
  const _FinancieroNoDisponible();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;

    return Padding(
      padding: const EdgeInsets.only(bottom: VeteSpacing.sm),
      child: Text(
        'No se pudo cargar el resumen financiero del período',
        key: const Key('financiero_error'),
        style: theme.textTheme.bodySmall
            ?.copyWith(color: colors.textSecondary),
      ),
    );
  }
}

class _Graficos extends StatelessWidget {
  final ResumenDashboard resumen;

  const _Graficos({required this.resumen});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    final serie = resumen.serieMensual;
    final sinConsultas = serie.isEmpty || serie.every((p) => p.consultas == 0);
    final sinPacientes =
        serie.isEmpty || serie.every((p) => p.pacientesNuevos == 0);
    final sinTurnos = resumen.turnosPorEstado.values.every((v) => v == 0);
    final sinTipos = resumen.consultasPorTipo.values.every((v) => v == 0);
    final totalConsultas =
        serie.fold<int>(0, (total, punto) => total + punto.consultas);

    final resumenTurnos = TurnoEstado.values
        .map((estado) =>
            '${estado.label} ${resumen.turnosPorEstado[estado] ?? 0}')
        .join(', ');
    final resumenTipos = TipoEvento.values
        .map((tipo) => '${tipo.label} ${resumen.consultasPorTipo[tipo] ?? 0}')
        .join(', ');

    return Column(
      children: [
        _chartCard(
          key: const Key('chart_consultas'),
          semantics:
              'Consultas por mes: ${serie.length} puntos, total $totalConsultas',
          title: 'Evolución mensual de consultas',
          subtitle: 'Consultas contabilizadas por mes calendario',
          sinDatos: sinConsultas,
          leyenda: [
            ChartLegendItem(color: colors.accent, label: 'Consultas'),
          ],
          child: ConsultasLineChart(serie: serie),
        ),
        _chartCard(
          key: const Key('chart_turnos_estado'),
          semantics: 'Turnos por estado: $resumenTurnos',
          title: 'Turnos por estado',
          subtitle: 'Distribución de turnos contabilizados',
          sinDatos: sinTurnos,
          leyenda: [
            for (final estado in TurnoEstado.values)
              ChartLegendItem(
                color: colorTurnoEstado(estado, colors),
                label: estado.label,
                value: '${resumen.turnosPorEstado[estado] ?? 0}',
              ),
          ],
          child: TurnosEstadoPieChart(
            turnosPorEstado: resumen.turnosPorEstado,
          ),
        ),
        _chartCard(
          key: const Key('chart_pacientes'),
          semantics: 'Pacientes nuevos por mes: ${serie.length} puntos, '
              'total ${resumen.pacientesNuevos}',
          title: 'Pacientes nuevos por mes',
          subtitle: 'Altas registradas por mes calendario',
          sinDatos: sinPacientes,
          leyenda: [
            ChartLegendItem(color: colors.primary, label: 'Pacientes nuevos'),
          ],
          child: PacientesBarChart(serie: serie),
        ),
        _chartCard(
          key: const Key('chart_tipos_evento'),
          semantics: 'Consultas por tipo de evento: $resumenTipos',
          title: 'Consultas por tipo de evento',
          subtitle: 'Distribución de consultas contabilizadas',
          sinDatos: sinTipos,
          leyenda: [
            for (final tipo in TipoEvento.values)
              ChartLegendItem(
                color: tipo.color(colors),
                label: tipo.label,
                value: '${resumen.consultasPorTipo[tipo] ?? 0}',
              ),
          ],
          child: TiposEventoBarChart(
            consultasPorTipo: resumen.consultasPorTipo,
          ),
        ),
      ],
    );
  }

  Widget _chartCard({
    required Key key,
    required String semantics,
    required String title,
    required String subtitle,
    required bool sinDatos,
    required List<Widget> leyenda,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: VeteSpacing.md),
      child: Semantics(
        container: true,
        label: semantics,
        child: ChartCard(
          key: key,
          title: title,
          subtitle: subtitle,
          sinDatos: sinDatos,
          leyenda: leyenda,
          child: child,
        ),
      ),
    );
  }
}

class _EstadoError extends StatelessWidget {
  final Object error;
  final VoidCallback onReintentar;

  const _EstadoError({required this.error, required this.onReintentar});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(VeteSpacing.xl),
      children: [
        Icon(Icons.error_outline, size: 48, color: colors.error),
        const SizedBox(height: VeteSpacing.md),
        Text(
          'No se pudieron cargar los reportes',
          key: const Key('reportes_error'),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: VeteSpacing.xs),
        Text(
          '$error',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall
              ?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: VeteSpacing.lg),
        Center(
          child: FilledButton.icon(
            key: const Key('btn_reintentar'),
            onPressed: onReintentar,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ),
      ],
    );
  }
}
