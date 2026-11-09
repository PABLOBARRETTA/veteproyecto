/// Border radius scale for the Vete application.
///
/// Provides a unified set of corner radius values following Material Design
/// principles with a standard medium radius (12px) for consistency.
///
/// **Usage:**
/// ```dart
/// Container(
///   decoration: BoxDecoration(
///     borderRadius: BorderRadius.circular(VeteRadii.md),
///   ),
/// )
/// ```
///
/// **Scale:**
/// - sm: 8px (subtle rounding)
/// - md: 12px (unified standard for cards/buttons)
/// - lg: 16px (prominent rounding)
/// - full: 9999px (pill shapes, circular elements)
abstract class VeteRadii {
  /// Small radius: 8px
  ///
  /// Use for: Subtle corner rounding, compact elements
  static const double sm = 8.0;

  /// Medium radius: 12px (unified standard)
  ///
  /// Use for: Cards, buttons, standard containers
  /// This is the default radius for most UI elements.
  static const double md = 12.0;

  /// Large radius: 16px
  ///
  /// Use for: Prominent elements, hero cards
  static const double lg = 16.0;

  /// Full radius: 9999px
  ///
  /// Use for: Pills, circular buttons, fully rounded elements
  /// The large value ensures complete rounding regardless of element size.
  static const double full = 9999.0;
}
