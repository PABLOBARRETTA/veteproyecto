import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/services/pdf_validation_service.dart';

void main() {
  group('PdfValidationService', () {
    test('should accept PDF exactly at the 2MB boundary', () {
      expect(
        () => PdfValidationService.validateSize(
          PdfValidationService.maxPdfSizeBytes,
        ),
        returnsNormally,
      );
    });

    test('should reject 2MB + 1 byte', () {
      expect(
        () => PdfValidationService.validateSize(
          PdfValidationService.maxPdfSizeBytes + 1,
        ),
        throwsA(isA<PdfSizeException>()),
      );
    });

    test('should throw with the centralized base message', () {
      try {
        PdfValidationService.validateSize(
          PdfValidationService.maxPdfSizeBytes + 1,
        );
        fail('Should have thrown PdfSizeException');
      } catch (e) {
        expect(e, isA<PdfSizeException>());
        expect((e as PdfSizeException).message, PdfValidationService.message);
        expect(e.toString(), PdfValidationService.message);
      }
    });
  });
}
