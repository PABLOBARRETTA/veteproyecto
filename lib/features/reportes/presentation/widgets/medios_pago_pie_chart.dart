import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';
import 'package:veteproyecto/features/reportes/presentation/utils/formato_moneda.dart';

/// Color asignado a cada medio de pago en el dashboard financiero.
Color colorMedioPago(MedioPago medio, VeteColors colors) {
  switch (medio) {
    case MedioPago.efectivo:
      return colors.success;
    case MedioPago.tarjetaDebito:
      return colors.accent;
    case MedioPago.tarjetaCredito:
      return colors.primary;
    case MedioPago.transferencia:
      return colors.info;
    case MedioPago.mercadoPago:
      return colors.warning;
  }
}

/// Torta interactiva de ingresos por medio de pago.
///
/// Al tocar una porción se resalta y muestra su monto. Los medios sin ingresos
/// aportan una porción de `0` sin generar errores.
class MediosPagoPieChart extends StatefulWidget {
  final Map<MedioPago, double> ingresosPorMedioPago;

  const MediosPagoPieChart({super.key, required this.ingresosPorMedioPago});

  @override
  State<MediosPagoPieChart> createState() => _MediosPagoPieChartState();
}

class _MediosPagoPieChartState extends State<MediosPagoPieChart> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;
    final total = widget.ingresosPorMedioPago.values.fold<double>(
      0,
      (suma, valor) => suma + valor,
    );

    if (total <= 0) return const SizedBox.shrink();

    final medios = MedioPago.values;

    return PieChart(
      PieChartData(
        sections: [
          for (var i = 0; i < medios.length; i++)
            PieChartSectionData(
              value: (widget.ingresosPorMedioPago[medios[i]] ?? 0).toDouble(),
              color: colorMedioPago(medios[i], colors),
              radius: i == _touchedIndex ? 52 : 42,
              showTitle: i == _touchedIndex,
              title: FormatoMoneda.formatear(
                widget.ingresosPorMedioPago[medios[i]] ?? 0,
              ),
              titleStyle: theme.textTheme.labelSmall?.copyWith(
                color: colors.onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
        sectionsSpace: 3,
        centerSpaceRadius: 38,
        startDegreeOffset: -90,
        pieTouchData: PieTouchData(
          enabled: true,
          touchCallback: (event, response) {
            final index =
                response?.touchedSection?.touchedSectionIndex ?? -1;
            if (index != _touchedIndex) {
              setState(() => _touchedIndex = index);
            }
          },
        ),
      ),
      duration: Duration.zero,
    );
  }
}
