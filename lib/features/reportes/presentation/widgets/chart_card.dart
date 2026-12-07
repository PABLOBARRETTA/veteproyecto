import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';

/// Card contenedora de un gráfico del dashboard.
///
/// Muestra título, subtítulo opcional, leyenda textual y el gráfico dentro de
/// un `AspectRatio(16/9)`. Si [sinDatos] es `true`, reemplaza el gráfico por
/// un placeholder explícito (REQ-108).
/// Ítem textual de leyenda para los gráficos del dashboard.
///
/// Combina color y texto para no depender solo del color (design,
/// Accesibilidad).
class ChartLegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final String? value;

  const ChartLegendItem({
    super.key,
    required this.color,
    required this.label,
    this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: VeteSpacing.xs),
        Text(
          value == null ? label : '$label ($value)',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}

class ChartCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final List<Widget> leyenda;
  final bool sinDatos;

  const ChartCard({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.leyenda = const [],
    this.sinDatos = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;

    return VeteCard(
      padding: const EdgeInsets.all(VeteSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium,
          ),
          if (subtitle != null) ...[
            const SizedBox(height: VeteSpacing.xs),
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colors.textSecondary),
            ),
          ],
          if (leyenda.isNotEmpty) ...[
            const SizedBox(height: VeteSpacing.sm),
            Wrap(
              spacing: VeteSpacing.md,
              runSpacing: VeteSpacing.xs,
              children: leyenda,
            ),
          ],
          const SizedBox(height: VeteSpacing.sm),
          AspectRatio(
            aspectRatio: 16 / 9,
            child: sinDatos
                ? Center(
                    child: Text(
                      'Sin datos en el período',
                      key: Key('chart_sin_datos_$title'),
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: colors.textSecondary),
                    ),
                  )
                : child,
          ),
        ],
      ),
    );
  }
}
