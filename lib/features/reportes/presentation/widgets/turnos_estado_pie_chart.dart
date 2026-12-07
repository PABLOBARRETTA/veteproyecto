import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';

/// Color Kanagawa asignado a cada estado de turno (design, UI Design).
Color colorTurnoEstado(TurnoEstado estado, VeteColors colors) {
  switch (estado) {
    case TurnoEstado.pendiente:
      return colors.warning;
    case TurnoEstado.confirmado:
      return colors.info;
    case TurnoEstado.cancelado:
      return colors.error;
    case TurnoEstado.atendido:
      return colors.success;
    case TurnoEstado.ausente:
      return colors.textSecondary;
  }
}

/// Donut de turnos por estado (REQ-105).
///
/// Se dibujan los 5 estados; los que no tienen turnos aportan una porción de
/// `0` sin generar errores. La animación es `Duration.zero` para tests
/// deterministas.
class TurnosEstadoPieChart extends StatelessWidget {
  final Map<TurnoEstado, int> turnosPorEstado;

  const TurnosEstadoPieChart({super.key, required this.turnosPorEstado});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    final total = turnosPorEstado.values.fold<int>(0, (suma, valor) {
      return suma + valor;
    });

    if (total == 0) return const SizedBox.shrink();

    return PieChart(
      PieChartData(
        sections: [
          for (final estado in TurnoEstado.values)
            PieChartSectionData(
              value: (turnosPorEstado[estado] ?? 0).toDouble(),
              color: colorTurnoEstado(estado, colors),
              radius: 40,
              showTitle: false,
            ),
        ],
        sectionsSpace: 3,
        centerSpaceRadius: 38,
        startDegreeOffset: -90,
        pieTouchData: PieTouchData(enabled: false),
      ),
      duration: Duration.zero,
    );
  }
}
