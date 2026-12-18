import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/presentation/extensions/tipo_evento_x.dart';

/// Etiquetas compactas para el eje X del gráfico de tipos de evento.
String etiquetaCortaTipoEvento(TipoEvento tipo) {
  switch (tipo) {
    case TipoEvento.consultaGeneral:
      return 'General';
    case TipoEvento.vacunacion:
      return 'Vacuna';
    case TipoEvento.cirugia:
      return 'Cirugía';
    case TipoEvento.desparasitacion:
      return 'Despar.';
  }
}

/// Barras de consultas por tipo de evento (REQ-107).
///
/// Un grupo por cada `TipoEvento`; los tipos sin consultas se dibujan con `0`.
class TiposEventoBarChart extends StatelessWidget {
  final Map<TipoEvento, int> consultasPorTipo;

  const TiposEventoBarChart({super.key, required this.consultasPorTipo});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;
    final labelStyle = theme.textTheme.labelSmall
        ?.copyWith(color: colors.textSecondary);

    final tipos = TipoEvento.values;
    final maximo = tipos.fold<int>(
      0,
      (maximo, tipo) {
        final valor = consultasPorTipo[tipo] ?? 0;
        return valor > maximo ? valor : maximo;
      },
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
                if (indice < 0 || indice >= tipos.length) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    etiquetaCortaTipoEvento(tipos[indice]),
                    style: labelStyle,
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < tipos.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: (consultasPorTipo[tipos[i]] ?? 0).toDouble(),
                  color: tipos[i].color(colors),
                  width: 18,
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
