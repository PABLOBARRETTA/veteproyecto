import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// Card base con estilos Kanagawa.
///
/// Usa [VeteRadii.md] para borderRadius y [VeteColors.surface] para fondo.
///
/// Example:
/// ```dart
/// VeteCard(
///   padding: const EdgeInsets.all(VeteSpacing.lg),
///   child: Text('Contenido'),
/// )
/// ```
class VeteCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? elevation;

  const VeteCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.elevation,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;

    Widget content = child;
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }

    return Card(
      color: colors.surface,
      elevation: elevation ?? 2,
      margin: margin,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VeteRadii.md),
      ),
      child: content,
    );
  }
}
