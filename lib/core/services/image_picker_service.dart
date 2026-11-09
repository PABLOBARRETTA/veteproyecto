/// Service abstraction for picking and compressing images
///
/// Provides a testable interface for image selection with automatic
/// compression and base64 encoding.
abstract class ImagePickerService {
  /// Picks an image from gallery and returns base64-encoded JPEG
  ///
  /// Returns null if user cancels or error occurs.
  /// Throws FormatException if image can't be decoded.
  ///
  /// Compression:
  /// - Resize to max 800x800px (preserves aspect ratio)
  /// - Encode as JPEG with quality 85%
  ///
  /// Expected output size: ~160KB for typical 1.8MB input
  Future<String?> pickAndCompressImage();
}
