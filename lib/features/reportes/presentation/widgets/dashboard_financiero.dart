import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/responsive_breakpoints.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_financiero.dart';
import 'package:veteproyecto/features/reportes/presentation/utils/formato_moneda.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/atenciones_profesional_bar_chart.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/chart_card.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/kpi_card.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/medios_pago_pie_chart.dart';

/// Sección financiera del dashboard de reportes.
///
/// Muestra tarjetas [KpiCard] con los totales del período, una torta
/// interactiva de ingresos por medio de pago, barras de atenciones por
/// profesional y el resumen de comprobantes.
class DashboardFinanciero extends StatelessWidget {
  final ResumenFinanciero resumen;

  const DashboardFinanciero({super.key, required this.resumen});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;
    final comprobantes = resumen.comprobantes;
    final mediosConIngresos = {
      for (final entry in resumen.ingresosPorMedioPago.entries)
        if (entry.value > 0) entry.key: entry.value,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Resumen financiero',
          key: const Key('financiero_titulo'),
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: VeteSpacing.sm),
        _KpiFinancieroGrid(resumen: resumen),
        if (resumen.sinActividad)
          Padding(
            padding: const EdgeInsets.only(top: VeteSpacing.sm),
            child: Text(
              'Sin movimientos financieros en el período',
              key: const Key('financiero_vacio'),
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colors.textSecondary),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: VeteSpacing.md),
          child: ChartCard(
            key: const Key('chart_medios_pago'),
            title: 'Ingresos por medio de pago',
            subtitle: 'Distribución de los movimientos de ingreso',
            sinDatos: mediosConIngresos.isEmpty,
            leyenda: [
              for (final medio in MedioPago.values)
                if ((resumen.ingresosPorMedioPago[medio] ?? 0) > 0)
                  ChartLegendItem(
                    color: colorMedioPago(medio, colors),
                    label: medio.label,
                    value: FormatoMoneda.formatear(
                      resumen.ingresosPorMedioPago[medio] ?? 0,
                    ),
                  ),
            ],
            child: MediosPagoPieChart(
              ingresosPorMedioPago: resumen.ingresosPorMedioPago,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: VeteSpacing.md),
          child: ChartCard(
            key: const Key('chart_atenciones_profesional'),
            title: 'Atenciones por profesional',
            subtitle: 'Órdenes de cobro no anuladas del período',
            sinDatos: resumen.sinAtenciones,
            child: AtencionesProfesionalBarChart(
              atencionesPorProfesional: resumen.atencionesPorProfesional,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: VeteSpacing.md),
          child: _ComprobantesResumenCard(comprobantes: comprobantes),
        ),
      ],
    );
  }
}

class _KpiFinancieroGrid extends StatelessWidget {
  final ResumenFinanciero resumen;

  const _KpiFinancieroGrid({required this.resumen});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    final crossAxisCount = context.isMobile
        ? 2
        : context.isTablet
            ? 3
            : 4;
    final balance = resumen.balance;

    return GridView.count(
      key: const Key('financiero_kpi_grid'),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: VeteSpacing.sm,
      mainAxisSpacing: VeteSpacing.sm,
      childAspectRatio: 1.5,
      children: [
        KpiCard(
          key: const Key('financiero_kpi_ingresos'),
          etiqueta: 'Ingresos totales',
          valor: FormatoMoneda.formatear(resumen.ingresosTotales),
          icono: Icons.trending_up,
          color: colors.success,
        ),
        KpiCard(
          key: const Key('financiero_kpi_egresos'),
          etiqueta: 'Egresos',
          valor: FormatoMoneda.formatear(resumen.egresosTotales),
          icono: Icons.trending_down,
          color: colors.error,
        ),
        KpiCard(
          key: const Key('financiero_kpi_balance'),
          etiqueta: 'Balance de caja',
          valor: FormatoMoneda.formatear(balance),
          icono: Icons.account_balance_wallet_outlined,
          color: balance < 0 ? colors.error : colors.accent,
        ),
        KpiCard(
          key: const Key('financiero_kpi_sesiones'),
          etiqueta: 'Sesiones cerradas',
          valor: '${resumen.sesionesCajaCerradas}',
          icono: Icons.point_of_sale_outlined,
          detalle: 'Dif. arqueo ${FormatoMoneda.formatear(resumen.diferenciaArqueo)}',
        ),
      ],
    );
  }
}

class _ComprobantesResumenCard extends StatelessWidget {
  final ResumenComprobantes comprobantes;

  const _ComprobantesResumenCard({required this.comprobantes});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;

    return VeteCard(
      key: const Key('financiero_comprobantes'),
      padding: const EdgeInsets.all(VeteSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Resumen de comprobantes',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: VeteSpacing.xs),
          Text(
            'Órdenes de cobro registradas en el período',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: VeteSpacing.sm),
          _FilaResumen(
            etiqueta: 'Pagadas',
            cantidad: comprobantes.pagadas,
            monto: comprobantes.montoPagado,
            color: colors.success,
          ),
          _FilaResumen(
            etiqueta: 'Pendientes',
            cantidad: comprobantes.pendientes,
            monto: comprobantes.montoPendiente,
            color: colors.warning,
          ),
          _FilaResumen(
            etiqueta: 'Anuladas',
            cantidad: comprobantes.anuladas,
            monto: null,
            color: colors.textSecondary,
          ),
          const SizedBox(height: VeteSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const Key('btn_ver_comprobantes'),
              onPressed: () => context.push('/reportes/comprobantes'),
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('Ver comprobantes'),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaResumen extends StatelessWidget {
  final String etiqueta;
  final int cantidad;
  final double? monto;
  final Color color;

  const _FilaResumen({
    required this.etiqueta,
    required this.cantidad,
    required this.monto,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VeteSpacing.xs),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: VeteSpacing.xs),
          Expanded(
            child: Text(
              etiqueta,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: colors.textPrimary),
            ),
          ),
          Text(
            '$cantidad',
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (monto != null) ...[
            const SizedBox(width: VeteSpacing.sm),
            SizedBox(
              width: 120,
              child: Text(
                FormatoMoneda.formatear(monto!),
                textAlign: TextAlign.end,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colors.textSecondary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
