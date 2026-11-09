

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';

/// Widget header for displaying pet details at the top of the detail page.
///
/// Shows the pet's avatar, name, species chip, and status chip.
class MascotaDetailHeader extends StatelessWidget {
  final Mascota mascota;

  const MascotaDetailHeader({super.key, required this.mascota});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Avatar
            CircleAvatar(
              radius: 45,
              backgroundColor: theme.extension<VeteColors>()?.background,
              backgroundImage: (mascota.foto != null && mascota.foto!.isNotEmpty)
                  ? MemoryImage(base64Decode(mascota.foto!))
                  : null,
              child: (mascota.foto == null || mascota.foto!.isEmpty)
                  ? Icon(
                      Icons.pets,
                      size: 40,
                      color: theme.extension<VeteColors>()?.primary,
                    )
                  : null,
            ),
            const SizedBox(height: 16),
            
            // Name
            Text(
              mascota.nombre,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            
            // Chips row
            Wrap(
              spacing: 8,
              children: [
                // Species chip with icon
                Chip(
                  avatar: Icon(
                    _getEspecieIcon(mascota.especie),
                    size: 18,
                  ),
                  label: Text(mascota.especie.displayName),
                ),
                
                // Status chip
                VeteChip(
                  label: mascota.estado ? 'Activo' : 'Dado de baja',
                  type: mascota.estado ? ChipType.success : ChipType.error,
                ),
              ],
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