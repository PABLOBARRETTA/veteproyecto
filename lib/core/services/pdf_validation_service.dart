class PdfValidationService {
  static const int maxPdfSizeBytes = 2 * 1024 * 1024; // 2MB

  /// Mensaje base único de rechazo (REQ-027).
  static const String message = 'El PDF supera el límite de 2MB. '
      'Por favor, comprima el archivo externamente.';

  /// Validate PDF file size
  /// Throws [PdfSizeException] if exceeds limit
  static void validateSize(int sizeBytes) {
    if (sizeBytes > maxPdfSizeBytes) {
      throw PdfSizeException(
        message,
        actualSize: sizeBytes,
        maxSize: maxPdfSizeBytes,
      );
    }
  }
}

class PdfSizeException implements Exception {
  final String message;
  final int actualSize;
  final int maxSize;

  PdfSizeException(
    this.message, {
    required this.actualSize,
    required this.maxSize,
  });

  @override
  String toString() => message;
}
