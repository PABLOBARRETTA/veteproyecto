import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/services/storage_monitor.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';

void main() {
  group('StorageMonitor', () {
    late int currentSize;
    late StorageMonitor monitor;

    setUp(() {
      currentSize = 0;
      monitor = StorageMonitor(readCurrentSize: () async => currentSize);
    });

    test('should use the injected size source', () async {
      currentSize = 6000;

      expect(await monitor.calculateCurrentStorageSize(), 6000);
    });

    test('should return approved when storage < 35MB', () async {
      final newFiles = [
        AttachmentFile(
          url: 'https://example.com/test.jpg',
          filename: 'test.jpg',
          type: AttachmentType.image,
          sizeBytes: 100000,
          uploadedAt: DateTime.now(),
        ),
      ];

      final result = await monitor.canAddFiles(newFiles);

      expect(result.level, StorageWarningLevel.none);
      expect(result.canProceed, true);
    });

    test('should return warning when storage 35-40MB', () async {
      currentSize = 36 * 1024 * 1024;

      final newFiles = [
        AttachmentFile(
          url: 'https://example.com/test.jpg',
          filename: 'test.jpg',
          type: AttachmentType.image,
          sizeBytes: 100000,
          uploadedAt: DateTime.now(),
        ),
      ];

      final result = await monitor.canAddFiles(newFiles);

      expect(result.level, StorageWarningLevel.info);
      expect(result.canProceed, true);
      expect(result.message, contains('MB / 40 MB usado'));
    });

    test('should return error when storage >= 40MB', () async {
      currentSize = 39 * 1024 * 1024 + 512 * 1024;

      final newFiles = [
        AttachmentFile(
          url: 'https://example.com/test.pdf',
          filename: 'test.pdf',
          type: AttachmentType.pdf,
          sizeBytes: 1024 * 1024,
          uploadedAt: DateTime.now(),
        ),
      ];

      final result = await monitor.canAddFiles(newFiles);

      expect(result.level, StorageWarningLevel.error);
      expect(result.canProceed, false);
      expect(result.message, contains('Almacenamiento lleno'));
    });
  });
}
