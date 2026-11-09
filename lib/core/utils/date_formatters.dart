import 'package:intl/intl.dart';

/// Date formatting utilities for the application.
///
/// Provides consistent date formatting across the app using Spanish locale.
class DateFormatters {
  // Private constructor to prevent instantiation
  DateFormatters._();
  
  /// Date formatter for dd/MM/yyyy format
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  
  /// DateTime formatter for dd/MM/yyyy HH:mm format
  static final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');
  
  /// Formats a date as dd/MM/yyyy
  ///
  /// Example: 2024-06-08 => 08/06/2024
  static String formatDate(DateTime date) {
    return _dateFormat.format(date);
  }
  
  /// Formats a date with time as dd/MM/yyyy HH:mm
  ///
  /// Example: 2024-06-08 14:30 => 08/06/2024 14:30
  static String formatDateTime(DateTime date) {
    return _dateTimeFormat.format(date);
  }
  
  /// Formats a nullable date as dd/MM/yyyy, returns empty string if null
  ///
  /// Example: null => ""
  /// Example: 2024-06-08 => 08/06/2024
  static String formatDateOrEmpty(DateTime? date) {
    if (date == null) return '';
    return formatDate(date);
  }
  
  /// Formats a nullable date as dd/MM/yyyy, returns placeholder if null
  ///
  /// Example: null => "-"
  /// Example: 2024-06-08 => 08/06/2024
  static String formatDateOrPlaceholder(
    DateTime? date, {
    String placeholder = '-',
  }) {
    if (date == null) return placeholder;
    return formatDate(date);
  }
}

/// Number formatting utilities for the application.
///
/// Provides consistent number formatting for weights and other measurements.
class NumberFormatters {
  // Private constructor to prevent instantiation
  NumberFormatters._();
  
  /// Number formatter for weight with 2 decimal places
  static final NumberFormat _weightFormat = NumberFormat('0.00');
  
  /// Formats a weight value with 2 decimal places
  ///
  /// Example: 5.5 => "5.50"
  /// Example: 10.123 => "10.12"
  static String formatWeight(num weight) {
    return _weightFormat.format(weight);
  }
  
  /// Formats a nullable weight with unit "kg", returns empty string if null
  ///
  /// Example: null => ""
  /// Example: 5.5 => "5.50 kg"
  static String formatWeightOrEmpty(num? weight) {
    if (weight == null) return '';
    return '${formatWeight(weight)} kg';
  }
  
  /// Formats a nullable weight with unit "kg", returns placeholder if null
  ///
  /// Example: null => "-"
  /// Example: 5.5 => "5.50 kg"
  static String formatWeightOrPlaceholder(
    num? weight, {
    String placeholder = '-',
  }) {
    if (weight == null) return placeholder;
    return '${formatWeight(weight)} kg';
  }
}
