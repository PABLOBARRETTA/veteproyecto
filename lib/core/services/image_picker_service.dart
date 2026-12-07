import 'dart:typed_data';

/// Service abstraction for picking and compressing images
///
/// Provides a testable interface for image selection with automatic
/// compression. Returns the compressed bytes to be uploaded to Storage.
abstract class ImagePickerService {
  /// Picks an image from gallery and returns compressed JPEG bytes
  ///
  /// Returns null if user cancels or error occurs.
  /// Throws FormatException if image can't be decoded.
  ///
  /// Compression:
  /// - Resize to max 800x800px (preserves aspect ratio)
  /// - Encode as JPEG with quality 85%
  ///
  /// Expected output size: ~160KB for typical 1.8MB input
  Future<Uint8List?> pickAndCompressImage();
}
