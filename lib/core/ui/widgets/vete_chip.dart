import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// Tipos semánticos de chips.
enum ChipType {
  success,
  error,
  warning,
  info,
}

/// Chip con colores semánticos de puntoVet.
///
/// Example:
/// ```dart
/// VeteChip(
///   label: 'Activo',
///   type: ChipType.success,
/// )
/// ```
class VeteChip extends StatelessWidget {
  final String label;
  final ChipType type;
  final IconData? icon;

  const VeteChip({
    super.key,
    required this.label,
    required this.type,
    this.icon,
  });

  Color _getBackgroundColor(VeteColors colors) {
    switch (type) {
      case ChipType.success:
        return colors.success;
      case ChipType.error:
        return colors.error;
      case ChipType.warning:
        return colors.warning;
      case ChipType.info:
        return colors.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;

    return Chip(
      backgroundColor: _getBackgroundColor(colors),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VeteRadii.sm),
      ),
      avatar:
          icon != null ? Icon(icon, size: 16, color: colors.onPrimary) : null,
      label: Text(
        label,
        style: TextStyle(color: colors.onPrimary),
      ),
    );
  }
}
