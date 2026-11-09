import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';

void main() {
  group('AttachmentFile Helper Class', () {
    final validUploadedAt = DateTime(2026, 8, 5, 10, 30);
    const sampleBase64 = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='; // 1x1 red pixel PNG

    test('should create AttachmentFile with all fields', () {
      // Arrange & Act
      final file = AttachmentFile(
        base64Data: sampleBase64,
        filename: 'test-image.png',
        type: AttachmentType.image,
        sizeBytes: 68,
        uploadedAt: validUploadedAt,
      );

      // Assert
      expect(file.base64Data, sampleBase64);
      expect(file.filename, 'test-image.png');
      expect(file.type, AttachmentType.image);
      expect(file.sizeBytes, 68);
      expect(file.uploadedAt, validUploadedAt);
    });

    test('should calculate correct estimatedStorageBytes', () {
      // Arrange
      const shortBase64 = 'abc123';
      final longBase64 = 'a' * 1000;

      final shortFile = AttachmentFile(
        base64Data: shortBase64,
        filename: 'short.txt',
        type: AttachmentType.pdf,
        sizeBytes: 6,
        uploadedAt: validUploadedAt,
      );

      final longFile = AttachmentFile(
        base64Data: longBase64,
        filename: 'long.txt',
        type: AttachmentType.pdf,
        sizeBytes: 1000,
        uploadedAt: validUploadedAt,
      );

      // Act & Assert
      expect(
        shortFile.estimatedStorageBytes,
        shortBase64.length,
        reason: 'estimatedStorageBytes debe retornar longitud de base64Data',
      );

      expect(
        longFile.estimatedStorageBytes,
        1000,
        reason: 'estimatedStorageBytes debe retornar longitud de base64Data',
      );
    });

    test('should serialize and deserialize correctly', () {
      // Arrange
      final original = AttachmentFile(
        base64Data: sampleBase64,
        filename: 'test-image.png',
        type: AttachmentType.image,
        sizeBytes: 68,
        uploadedAt: validUploadedAt,
      );

      // Act
      final map = original.toMap();
      final deserialized = AttachmentFile.fromMap(map);

      // Assert - Roundtrip sin pérdida de datos
      expect(deserialized.base64Data, original.base64Data);
      expect(deserialized.filename, original.filename);
      expect(deserialized.type, original.type);
      expect(deserialized.sizeBytes, original.sizeBytes);
      expect(deserialized.uploadedAt, original.uploadedAt);

      // Assert - Estructura del Map
      expect(map['base64Data'], sampleBase64);
      expect(map['filename'], 'test-image.png');
      expect(map['type'], 'image');
      expect(map['sizeBytes'], 68);
      expect(map['uploadedAt'], validUploadedAt.toIso8601String());
    });

    test('should handle PDF type correctly', () {
      // Arrange & Act
      final pdfFile = AttachmentFile(
        base64Data: 'JVBERi0xLjQK', // PDF header in base64
        filename: 'document.pdf',
        type: AttachmentType.pdf,
        sizeBytes: 1024,
        uploadedAt: validUploadedAt,
      );

      final map = pdfFile.toMap();

      // Assert
      expect(map['type'], 'pdf');
      expect(pdfFile.type, AttachmentType.pdf);
    });
  });
}
