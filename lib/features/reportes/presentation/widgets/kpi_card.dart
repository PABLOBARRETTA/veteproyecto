import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';

/// Tarjeta de KPI reutilizable para el dashboard de reportes.
///
/// Acepta un [valor] ya formateado (texto) para poder mostrar tanto conteos
/// enteros como montos monetarios. Opcionalmente muestra un [detalle] debajo
/// del valor.
class KpiCard extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final IconData icono;
  final Color? color;
  final String? detalle;

  const KpiCard({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.icono,
    this.color,
    this.detalle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;
    final iconColor = color ?? colors.accent;

    return VeteCard(
      padding: const EdgeInsets.all(VeteSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icono, size: 18, color: iconColor),
              const SizedBox(width: VeteSpacing.xs),
              Expanded(
                child: Text(
                  etiqueta,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: colors.textSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                valor,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: iconColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (detalle != null)
                Text(
                  detalle!,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: colors.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
