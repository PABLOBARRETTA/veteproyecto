/// Design tokens barrel file.
///
/// Exports all design tokens (colors, spacing, radii) in a single import.
///
/// **Usage:**
/// ```dart
/// import 'package:veteproyecto/core/ui/tokens/tokens.dart';
///
/// // Now you can access:
/// VeteColors.light()
/// VeteSpacing.md
/// VeteRadii.md
/// ```
///
/// This barrel file simplifies imports across the application by providing
/// all foundational design tokens through a single entry point.
library;

export 'vete_colors.dart';
export 'vete_radii.dart';
export 'vete_spacing.dart';
