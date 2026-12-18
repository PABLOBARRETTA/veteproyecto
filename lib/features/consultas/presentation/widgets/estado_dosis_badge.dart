import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';
import 'package:veteproyecto/features/consultas/presentation/extensions/estado_dosis_x.dart';

/// Badge coloreado con el estado calculado de una dosis (REQ-041/045).
class EstadoDosisBadge extends StatelessWidget {
  final EstadoDosis estado;

  const EstadoDosisBadge({super.key, required this.estado});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    final color = estado.color(colors);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: VeteSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(VeteRadii.sm),
        border: Border.all(color: color),
      ),
      child: Text(
        estado.label,
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
