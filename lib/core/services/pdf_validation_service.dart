class PdfValidationService {
  static const int maxPdfSizeBytes = 2 * 1024 * 1024; // 2MB
  
  /// Validate PDF file size
  /// Throws [PdfSizeException] if exceeds limit
  static void validateSize(int sizeBytes) {
    if (sizeBytes > maxPdfSizeBytes) {
      throw PdfSizeException(
        'El PDF supera el límite de 2MB. Por favor, comprima el archivo externamente.',
        actualSize: sizeBytes,
        maxSize: maxPdfSizeBytes,
      );
    }
  }
  
  /// Format size in MB for display
  static String formatSizeMB(int bytes) {
    return (bytes / (1024 * 1024)).toStringAsFixed(1);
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
