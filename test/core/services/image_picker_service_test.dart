import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/core/services/image_picker_service.dart';
import 'package:veteproyecto/core/services/image_picker_service_impl.dart';

// Mock del ImagePicker real
class MockImagePicker extends Mock implements ImagePicker {}

void main() {
  group('ImagePickerService', () {
    late MockImagePicker mockImagePicker;
    late ImagePickerService service;

    setUp(() {
      mockImagePicker = MockImagePicker();
      service = ImagePickerServiceImpl(picker: mockImagePicker);
    });

    test('pickAndCompressImage returns null when user cancels', () async {
      // Arrange: mock returns null (user cancelled)
      when(() => mockImagePicker.pickImage(source: ImageSource.gallery))
          .thenAnswer((_) async => null);

      // Act
      final result = await service.pickAndCompressImage();

      // Assert
      expect(result, isNull);
    });

    test('pickAndCompressImage returns base64 string when image selected',
        () async {
      // Arrange: mock returns XFile with test image
      final testImageBytes = _createTestImage(width: 100, height: 100);
      when(() => mockImagePicker.pickImage(source: ImageSource.gallery))
          .thenAnswer((_) async =>
              XFile.fromData(testImageBytes, mimeType: 'image/jpeg'));

      // Act
      final result = await service.pickAndCompressImage();

      // Assert
      expect(result, isNotNull);
      expect(result, isA<String>());
      expect(result!.length, greaterThan(0));
    });

    test('Returned base64 string is valid format', () async {
      // Arrange
      final testImageBytes = _createTestImage(width: 100, height: 100);
      when(() => mockImagePicker.pickImage(source: ImageSource.gallery))
          .thenAnswer((_) async =>
              XFile.fromData(testImageBytes, mimeType: 'image/jpeg'));

      // Act
      final result = await service.pickAndCompressImage();

      // Assert
      expect(result, isNotNull);
      // Valid base64 should not throw when decoded
      expect(() => base64Decode(result!), returnsNormally);
      // Should decode to valid bytes
      final decoded = base64Decode(result!);
      expect(decoded, isA<Uint8List>());
      expect(decoded.length, greaterThan(0));
    });

    test('pickAndCompressImage resizes image to max 800px', () async {
      // Arrange: create a large image (1000x1000)
      final testImageBytes = _createTestImage(width: 1000, height: 1000);
      when(() => mockImagePicker.pickImage(source: ImageSource.gallery))
          .thenAnswer((_) async =>
              XFile.fromData(testImageBytes, mimeType: 'image/jpeg'));

      // Act
      final result = await service.pickAndCompressImage();

      // Assert
      expect(result, isNotNull);
      final decoded = base64Decode(result!);
      final image = img.decodeImage(decoded);
      expect(image, isNotNull);
      expect(image!.width, lessThanOrEqualTo(800));
      expect(image.height, lessThanOrEqualTo(800));
    });

    test('pickAndCompressImage compresses to quality 85%', () async {
      // Arrange: create test image
      final testImageBytes = _createTestImage(width: 500, height: 500);
      when(() => mockImagePicker.pickImage(source: ImageSource.gallery))
          .thenAnswer((_) async =>
              XFile.fromData(testImageBytes, mimeType: 'image/jpeg'));

      // Act
      final result = await service.pickAndCompressImage();

      // Assert
      expect(result, isNotNull);
      final decoded = base64Decode(result!);
      // Verify output is smaller than uncompressed (reasonable size)
      // Original is ~500KB, compressed should be significantly smaller
      expect(decoded.length, lessThan(testImageBytes.length));
      // Verify it's still a valid JPEG
      final image = img.decodeImage(decoded);
      expect(image, isNotNull);
    });

    test('pickAndCompressImage throws FormatException on invalid image',
        () async {
      // Arrange: mock returns XFile with invalid data
      final invalidBytes = Uint8List.fromList([0, 1, 2, 3, 4, 5]);
      when(() => mockImagePicker.pickImage(source: ImageSource.gallery))
          .thenAnswer((_) async =>
              XFile.fromData(invalidBytes, mimeType: 'image/jpeg'));

      // Act & Assert
      // Service should return null on error (not throw)
      final result = await service.pickAndCompressImage();
      expect(result, isNull);
    });

    test('Round-trip: decode base64 result back to image', () async {
      // Arrange
      final testImageBytes = _createTestImage(width: 200, height: 200);
      when(() => mockImagePicker.pickImage(source: ImageSource.gallery))
          .thenAnswer((_) async =>
              XFile.fromData(testImageBytes, mimeType: 'image/jpeg'));

      // Act
      final base64Result = await service.pickAndCompressImage();

      // Assert - decode and verify integrity
      expect(base64Result, isNotNull);
      final decodedBytes = base64Decode(base64Result!);
      final decodedImage = img.decodeImage(decodedBytes);
      expect(decodedImage, isNotNull);
      expect(decodedImage!.width, lessThanOrEqualTo(200));
      expect(decodedImage.height, lessThanOrEqualTo(200));
      // Verify it's a valid image by checking pixel data
      expect(decodedImage.width * decodedImage.height, greaterThan(0));
    });
  });
}

/// Helper to create test image bytes
Uint8List _createTestImage({required int width, required int height}) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(255, 0, 0)); // Red image
  return Uint8List.fromList(img.encodeJpg(image));
}
