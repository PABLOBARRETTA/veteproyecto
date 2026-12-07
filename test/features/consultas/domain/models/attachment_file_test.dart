import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';

void main() {
  group('AttachmentFile Helper Class', () {
    final validUploadedAt = DateTime(2026, 8, 5, 10, 30);
    const sampleUrl =
        'https://supabase.co/storage/v1/object/public/adjuntos_medicos/consultas/c1/a.png';

    test('should create AttachmentFile with all fields', () {
      final file = AttachmentFile(
        url: sampleUrl,
        filename: 'test-image.png',
        type: AttachmentType.image,
        sizeBytes: 68,
        uploadedAt: validUploadedAt,
      );

      expect(file.url, sampleUrl);
      expect(file.filename, 'test-image.png');
      expect(file.type, AttachmentType.image);
      expect(file.sizeBytes, 68);
      expect(file.uploadedAt, validUploadedAt);
      expect(file.isPending, isFalse);
    });

    test('should report pending state only for files with bytes and no url',
        () {
      final pending = AttachmentFile(
        bytes: Uint8List.fromList([1, 2, 3]),
        filename: 'pending.png',
        type: AttachmentType.image,
        sizeBytes: 3,
        uploadedAt: validUploadedAt,
      );

      expect(pending.isPending, isTrue);
      expect(pending.contentType, 'image/jpeg');
      expect(AttachmentFile.fromUrl(sampleUrl).isPending, isFalse);
    });

    test('should calculate estimatedStorageBytes from sizeBytes', () {
      final shortFile = AttachmentFile(
        url: sampleUrl,
        filename: 'short.txt',
        type: AttachmentType.pdf,
        sizeBytes: 6,
        uploadedAt: validUploadedAt,
      );

      final longFile = AttachmentFile(
        url: sampleUrl,
        filename: 'long.txt',
        type: AttachmentType.pdf,
        sizeBytes: 1000,
        uploadedAt: validUploadedAt,
      );

      expect(shortFile.estimatedStorageBytes, 6);
      expect(longFile.estimatedStorageBytes, 1000);
    });

    test('should serialize and deserialize correctly', () {
      final original = AttachmentFile(
        url: sampleUrl,
        filename: 'test-image.png',
        type: AttachmentType.image,
        sizeBytes: 68,
        uploadedAt: validUploadedAt,
      );

      final map = original.toMap();
      final deserialized = AttachmentFile.fromMap(map);

      expect(deserialized.url, original.url);
      expect(deserialized.filename, original.filename);
      expect(deserialized.type, original.type);
      expect(deserialized.sizeBytes, original.sizeBytes);
      expect(deserialized.uploadedAt, original.uploadedAt);

      expect(map['url'], sampleUrl);
      expect(map['filename'], 'test-image.png');
      expect(map['type'], 'image');
      expect(map['sizeBytes'], 68);
      expect(map['uploadedAt'], validUploadedAt.toIso8601String());
    });

    test('should handle PDF type correctly', () {
      const pdfUrl =
          'https://supabase.co/storage/v1/object/public/adjuntos_medicos/c1/document.pdf';
      final pdfFile = AttachmentFile.fromUrl(
        pdfUrl,
        filename: 'document.pdf',
        uploadedAt: validUploadedAt,
      );

      expect(pdfFile.type, AttachmentType.pdf);
      expect(pdfFile.contentType, 'application/pdf');
      expect(pdfFile.toMap()['type'], 'pdf');
    });
  });
}
