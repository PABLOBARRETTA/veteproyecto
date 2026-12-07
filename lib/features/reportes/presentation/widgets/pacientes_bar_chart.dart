import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_dashboard.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/mes_label.dart';

/// Barras de pacientes nuevos por mes (REQ-106).
///
/// Un grupo por mes calendario del período, incluidos los meses sin altas.
class PacientesBarChart extends StatelessWidget {
  final List<PuntoSerieMensual> serie;

  const PacientesBarChart({super.key, required this.serie});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;
    final labelStyle = theme.textTheme.labelSmall
        ?.copyWith(color: colors.textSecondary);

    if (serie.isEmpty) return const SizedBox.shrink();

    final maximo = serie.fold<int>(
      0,
      (maximo, punto) =>
          punto.pacientesNuevos > maximo ? punto.pacientesNuevos : maximo,
    );
    final double maxY =
        maximo == 0 ? 1.0 : (maximo * 1.2).ceilToDouble();
    final double interval = maxY <= 4 ? 1.0 : (maxY / 4).ceilToDouble();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        minY: 0,
        maxY: maxY,
        barTouchData: BarTouchData(enabled: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: interval,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: colors.divider, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              interval: interval,
              getTitlesWidget: (value, meta) => Text(
                '${value.toInt()}',
                style: labelStyle,
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final indice = value.round();
                if (indice < 0 || indice >= serie.length) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(mesLabel(serie[indice].mes), style: labelStyle),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < serie.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: serie[i].pacientesNuevos.toDouble(),
                  color: colors.primary,
                  width: 14,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            ),
        ],
      ),
      duration: Duration.zero,
    );
  }
}
