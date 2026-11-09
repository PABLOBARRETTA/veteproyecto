import 'package:flutter/widgets.dart';

/// Responsive breakpoints constants for the application.
///
/// Defines screen size thresholds:
/// - Mobile: < 768px
/// - Tablet: 768px - 1023px
/// - Desktop: >= 1024px
class Breakpoints {
  /// Mobile breakpoint threshold (768px)
  static const int mobile = 768;
  
  /// Tablet breakpoint threshold (1024px)
  static const int tablet = 1024;
  
  // Private constructor to prevent instantiation
  Breakpoints._();
}

/// Extension on BuildContext to check current screen size category.
extension ResponsiveExtension on BuildContext {
  /// Returns true if screen width is less than 768px (mobile)
  bool get isMobile {
    final width = MediaQuery.of(this).size.width;
    return width < Breakpoints.mobile;
  }
  
  /// Returns true if screen width is between 768px and 1023px (tablet)
  bool get isTablet {
    final width = MediaQuery.of(this).size.width;
    return width >= Breakpoints.mobile && width < Breakpoints.tablet;
  }
  
  /// Returns true if screen width is 1024px or greater (desktop)
  bool get isDesktop {
    final width = MediaQuery.of(this).size.width;
    return width >= Breakpoints.tablet;
  }
  
  /// Returns the current screen width in pixels
  double get screenWidth => MediaQuery.of(this).size.width;
  
  /// Returns the current screen height in pixels
  double get screenHeight => MediaQuery.of(this).size.height;
}
