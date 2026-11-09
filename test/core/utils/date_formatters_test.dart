import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/utils/date_formatters.dart';

void main() {
  group('DateFormatters', () {
    test('formatDate should format date as dd/MM/yyyy', () {
      final date = DateTime(2024, 6, 8, 14, 30, 0);
      final formatted = DateFormatters.formatDate(date);
      expect(formatted, '08/06/2024');
    });

    test('formatDateTime should format date as dd/MM/yyyy HH:mm', () {
      final date = DateTime(2024, 6, 8, 14, 30, 0);
      final formatted = DateFormatters.formatDateTime(date);
      expect(formatted, '08/06/2024 14:30');
    });

    test('formatDate should handle single digit day and month', () {
      final date = DateTime(2024, 1, 5);
      final formatted = DateFormatters.formatDate(date);
      expect(formatted, '05/01/2024');
    });

    test('formatDateTime should handle single digit hour and minute', () {
      final date = DateTime(2024, 1, 5, 9, 5, 0);
      final formatted = DateFormatters.formatDateTime(date);
      expect(formatted, '05/01/2024 09:05');
    });

    test('formatDateOrEmpty should return formatted date for non-null', () {
      final date = DateTime(2024, 6, 8);
      final formatted = DateFormatters.formatDateOrEmpty(date);
      expect(formatted, '08/06/2024');
    });

    test('formatDateOrEmpty should return empty string for null', () {
      final formatted = DateFormatters.formatDateOrEmpty(null);
      expect(formatted, '');
    });

    test('formatDateOrPlaceholder should return formatted date for non-null',
        () {
      final date = DateTime(2024, 6, 8);
      final formatted = DateFormatters.formatDateOrPlaceholder(date);
      expect(formatted, '08/06/2024');
    });

    test('formatDateOrPlaceholder should return placeholder for null', () {
      final formatted = DateFormatters.formatDateOrPlaceholder(null);
      expect(formatted, '-');
    });

    test(
        'formatDateOrPlaceholder should return custom placeholder when provided',
        () {
      final formatted =
          DateFormatters.formatDateOrPlaceholder(null, placeholder: 'N/A');
      expect(formatted, 'N/A');
    });
  });

  group('NumberFormatters', () {
    test('formatWeight should format with 2 decimal places', () {
      expect(NumberFormatters.formatWeight(5.5), '5.50');
      expect(NumberFormatters.formatWeight(10.123), '10.12');
      expect(NumberFormatters.formatWeight(0.05), '0.05');
    });

    test('formatWeight should handle whole numbers', () {
      expect(NumberFormatters.formatWeight(10), '10.00');
      expect(NumberFormatters.formatWeight(0), '0.00');
    });

    test('formatWeightOrEmpty should return formatted weight for non-null', () {
      expect(NumberFormatters.formatWeightOrEmpty(5.5), '5.50 kg');
      expect(NumberFormatters.formatWeightOrEmpty(10.123), '10.12 kg');
    });

    test('formatWeightOrEmpty should return empty string for null', () {
      expect(NumberFormatters.formatWeightOrEmpty(null), '');
    });

    test('formatWeightOrPlaceholder should return formatted weight for non-null',
        () {
      expect(NumberFormatters.formatWeightOrPlaceholder(5.5), '5.50 kg');
    });

    test('formatWeightOrPlaceholder should return placeholder for null', () {
      expect(NumberFormatters.formatWeightOrPlaceholder(null), '-');
    });

    test(
        'formatWeightOrPlaceholder should return custom placeholder when provided',
        () {
      expect(
        NumberFormatters.formatWeightOrPlaceholder(null, placeholder: 'N/A'),
        'N/A',
      );
    });
  });
}
