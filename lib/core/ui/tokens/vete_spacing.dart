/// Spacing scale for the Vete application.
///
/// Provides a consistent set of spacing values following a progressive scale
/// from extra-small (4px) to extra-extra-extra-large (48px).
///
/// **Usage:**
/// ```dart
/// Padding(
///   padding: EdgeInsets.all(VeteSpacing.md),
///   child: Text('Example'),
/// )
/// ```
///
/// **Scale:**
/// - xs: 4px (tight spacing, icon padding)
/// - sm: 8px (compact lists, chip padding)
/// - md: 12px (default spacing, card padding)
/// - lg: 16px (section spacing)
/// - xl: 24px (large sections)
/// - xxl: 32px (page margins)
/// - xxxl: 48px (hero spacing)
abstract class VeteSpacing {
  /// Extra small spacing: 4px
  ///
  /// Use for: Icon padding, tight layouts
  static const double xs = 4.0;

  /// Small spacing: 8px
  ///
  /// Use for: Compact lists, chip internal padding
  static const double sm = 8.0;

  /// Medium spacing: 12px (default)
  ///
  /// Use for: Standard padding, card internal spacing
  static const double md = 12.0;

  /// Large spacing: 16px
  ///
  /// Use for: Section spacing, list item padding
  static const double lg = 16.0;

  /// Extra large spacing: 24px
  ///
  /// Use for: Large section gaps, prominent spacing
  static const double xl = 24.0;

  /// Extra extra large spacing: 32px
  ///
  /// Use for: Page margins, major section separators
  static const double xxl = 32.0;

  /// Extra extra extra large spacing: 48px
  ///
  /// Use for: Hero section spacing, dramatic separation
  static const double xxxl = 48.0;
}
