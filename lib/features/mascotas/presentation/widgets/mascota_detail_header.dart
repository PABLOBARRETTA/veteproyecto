

import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';

/// Widget header compacto para la parte superior de la pantalla de detalle.
///
/// Muestra avatar, nombre y chips de especie/estado en una sola fila
/// horizontal (en vez de columna apilada) para dejar más espacio vertical
/// al contenido de cada pestaña (Historia Clínica, Vacunación), que son las
/// que más necesitan espacio para listas/timeline.
class MascotaDetailHeader extends StatelessWidget {
  final Mascota mascota;

  const MascotaDetailHeader({super.key, required this.mascota});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: 28,
              backgroundColor: theme.extension<VeteColors>()?.background,
              backgroundImage: (mascota.foto?.startsWith('http') ?? false)
                  ? NetworkImage(mascota.foto!)
                  : null,
              child: !(mascota.foto?.startsWith('http') ?? false)
                  ? Icon(
                      Icons.pets,
                      size: 24,
                      color: theme.extension<VeteColors>()?.primary,
                    )
                  : null,
            ),
            const SizedBox(width: 12),

            // Nombre + chips
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    mascota.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _CompactChip(
                        icon: _getEspecieIcon(mascota.especie),
                        label: mascota.especie.displayName,
                      ),
                      VeteChip(
                        label: mascota.estado ? 'Activo' : 'Dado de baja',
                        type: mascota.estado
                            ? ChipType.success
                            : ChipType.error,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getEspecieIcon(Especie especie) {
    switch (especie) {
      case Especie.perro:
      case Especie.gato:
        return Icons.pets;
      case Especie.ave:
        return Icons.flutter_dash; // Closest to bird
      case Especie.reptil:
        return Icons.nature_people;
      case Especie.roedor:
        return Icons.pest_control;
      case Especie.otro:
        return Icons.help_outline;
    }
  }
}

/// Chip compacto (densidad reducida, sin el padding generoso del Chip
/// default de Material) usado para la especie en el header achicado.
class _CompactChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _CompactChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Chip(
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      avatar: Icon(icon, size: 14),
      label: Text(label, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}