import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_dashboard.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/mes_label.dart';

/// Gráfico de evolución mensual de consultas (REQ-104).
///
/// Un punto por mes calendario del período, incluidos los meses con valor `0`.
/// La animación se fija en `Duration.zero` para que los tests de widget sean
/// deterministas (design, UI Design).
class ConsultasLineChart extends StatelessWidget {
  final List<PuntoSerieMensual> serie;

  const ConsultasLineChart({super.key, required this.serie});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;
    final labelStyle = theme.textTheme.labelSmall
        ?.copyWith(color: colors.textSecondary);

    if (serie.isEmpty) return const SizedBox.shrink();

    final maximo = serie.fold<int>(
      0,
      (maximo, punto) => punto.consultas > maximo ? punto.consultas : maximo,
    );
    final double maxY =
        maximo == 0 ? 1.0 : (maximo * 1.2).ceilToDouble();
    final double interval = maxY <= 4 ? 1.0 : (maxY / 4).ceilToDouble();
    final bool unicoPunto = serie.length == 1;
    final double minX = unicoPunto ? -1.0 : 0.0;
    final double maxX = unicoPunto ? 1.0 : (serie.length - 1).toDouble();

    return LineChart(
      LineChartData(
        minX: minX,
        maxX: maxX,
        minY: 0,
        maxY: maxY,
        lineTouchData: const LineTouchData(enabled: false),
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
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < serie.length; i++)
                FlSpot(i.toDouble(), serie[i].consultas.toDouble()),
            ],
            isCurved: false,
            color: colors.accent,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: colors.accent.withValues(alpha: 0.15),
            ),
          ),
        ],
      ),
      duration: Duration.zero,
    );
  }
}
