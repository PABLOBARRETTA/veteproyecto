import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import 'image_picker_service.dart';

/// Concrete implementation of ImagePickerService
///
/// Uses image_picker for file selection and image package for compression.
/// Follows strict compression requirements: max 800x800px, JPEG quality 85%.
class ImagePickerServiceImpl implements ImagePickerService {
  final ImagePicker _picker;

  ImagePickerServiceImpl({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  @override
  Future<String?> pickAndCompressImage() async {
    try {
      // 1. Pick image from gallery
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
      );

      if (pickedFile == null) return null; // User cancelled

      // 2. Read bytes
      final Uint8List originalBytes = await pickedFile.readAsBytes();

      // 3. Decode image
      final img.Image? image = img.decodeImage(originalBytes);
      if (image == null) {
        throw FormatException('Unable to decode image');
      }

      // 4. Resize to max 800x800 (preserves aspect ratio)
      final img.Image resized = _resizeImage(image, maxSize: 800);

      // 5. Compress as JPEG quality 85%
      final List<int> compressedBytes = img.encodeJpg(resized, quality: 85);

      // 6. Convert to base64
      final String base64String = base64Encode(compressedBytes);

      return base64String;
    } catch (e) {
      // Log error in production
      return null;
    }
  }

  /// Resizes image to fit within maxSize x maxSize while preserving aspect ratio
  img.Image _resizeImage(img.Image image, {required int maxSize}) {
    int width = image.width;
    int height = image.height;

    if (width <= maxSize && height <= maxSize) {
      return image; // Already small enough
    }

    // Calculate new dimensions preserving aspect ratio
    if (width > height) {
      height = (height * maxSize / width).round();
      width = maxSize;
    } else {
      width = (width * maxSize / height).round();
      height = maxSize;
    }

    return img.copyResize(
      image,
      width: width,
      height: height,
      interpolation: img.Interpolation.linear,
    );
  }
}
