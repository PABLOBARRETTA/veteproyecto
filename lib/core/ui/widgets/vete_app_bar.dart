import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// AppBar reutilizable con branding Vete (logo + título).
///
/// Muestra el logo de la veterinaria a la izquierda seguido del [title].
///
/// Example:
/// ```dart
/// VeteAppBar(
///   title: 'Mascotas',
///   actions: [
///     IconButton(
///       icon: const Icon(Icons.add),
///       onPressed: () => context.go('/mascotas/nuevo'),
///     ),
///   ],
/// )
/// ```
class VeteAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Color? backgroundColor;
  final bool showLogo;

  const VeteAppBar({
    super.key,
    required this.title,
    this.actions,
    this.backgroundColor,
    this.showLogo = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;

    return AppBar(
      backgroundColor: backgroundColor ?? colors.primary,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showLogo) ...[
            Image.asset(
              'assets/images/logovet.png',
              height: 48,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: VeteSpacing.md),
          ],
          Text(title),
        ],
      ),
      actions: actions,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
