import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_financiero.dart';

/// Etiqueta compacta para el eje X del gráfico de atenciones por profesional.
String etiquetaCortaProfesional(AtencionProfesional atencion) {
  final nombre = atencion.nombre.trim();
  if (nombre.isEmpty) return '—';
  if (nombre.length <= 10) return nombre;
  return '${nombre.substring(0, 9)}…';
}

/// Barras interactivas de atenciones por profesional.
///
/// Al tocar una barra se muestra un tooltip con el nombre completo, la cantidad
/// de atenciones y el monto cobrado.
class AtencionesProfesionalBarChart extends StatelessWidget {
  final List<AtencionProfesional> atencionesPorProfesional;

  const AtencionesProfesionalBarChart({
    super.key,
    required this.atencionesPorProfesional,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;
    final labelStyle = theme.textTheme.labelSmall
        ?.copyWith(color: colors.textSecondary);

    if (atencionesPorProfesional.isEmpty) return const SizedBox.shrink();

    final maximo = atencionesPorProfesional.fold<int>(
      0,
      (maximo, atencion) =>
          atencion.atenciones > maximo ? atencion.atenciones : maximo,
    );
    final double maxY = maximo == 0 ? 1.0 : (maximo * 1.2).ceilToDouble();
    final double interval = maxY <= 4 ? 1.0 : (maxY / 4).ceilToDouble();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        minY: 0,
        maxY: maxY,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => colors.primary,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final atencion = atencionesPorProfesional[groupIndex];
              return BarTooltipItem(
                '${atencion.nombre}\n'
                '${atencion.atenciones} atenciones',
                theme.textTheme.labelSmall?.copyWith(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.bold,
                    ) ??
                    const TextStyle(color: Colors.white),
              );
            },
          ),
        ),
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
              reservedSize: 28,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final indice = value.round();
                if (indice < 0 || indice >= atencionesPorProfesional.length) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    etiquetaCortaProfesional(
                      atencionesPorProfesional[indice],
                    ),
                    style: labelStyle,
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < atencionesPorProfesional.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: atencionesPorProfesional[i].atenciones.toDouble(),
                  color: colors.accent,
                  width: 16,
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
