import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/services/pdf_validation_service.dart';

void main() {
  group('PdfValidationService', () {
    test('should accept PDF <= 2MB', () {
      // Arrange
      final validSize = 1 * 1024 * 1024; // 1MB
      
      // Act & Assert
      expect(
        () => PdfValidationService.validateSize(validSize),
        returnsNormally,
      );
    });
    
    test('should reject PDF > 2MB', () {
      // Arrange
      final invalidSize = 3 * 1024 * 1024; // 3MB
      
      // Act & Assert
      expect(
        () => PdfValidationService.validateSize(invalidSize),
        throwsA(isA<PdfSizeException>()),
      );
    });
    
    test('should throw with correct error message', () {
      // Arrange
      final invalidSize = (2.5 * 1024 * 1024).toInt(); // 2.5MB
      
      // Act & Assert
      try {
        PdfValidationService.validateSize(invalidSize);
        fail('Should have thrown PdfSizeException');
      } catch (e) {
        expect(e, isA<PdfSizeException>());
        expect(
          e.toString(),
          'El PDF supera el límite de 2MB. Por favor, comprima el archivo externamente.',
        );
      }
    });
  });
}
