import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';

typedef StorageSizeReader = Future<int> Function();

enum StorageWarningLevel {
  none,    // < 35MB
  info,    // 35-40MB
  error;   // >= 40MB
}

class StorageCheckResult {
  final StorageWarningLevel level;
  final int currentSizeBytes;
  final int projectedSizeBytes;
  final int availableBytes;
  final String message;
  
  const StorageCheckResult({
    required this.level,
    required this.currentSizeBytes,
    required this.projectedSizeBytes,
    required this.availableBytes,
    required this.message,
  });
  
  bool get canProceed => level != StorageWarningLevel.error;
}

class StorageMonitor {
  static const int maxTotalSize = 40 * 1024 * 1024; // 40MB
  static const int warningThreshold = 35 * 1024 * 1024; // 35MB
  
  final StorageSizeReader _readCurrentSize;

  StorageMonitor({required StorageSizeReader readCurrentSize})
      : _readCurrentSize = readCurrentSize;

  Future<int> calculateCurrentStorageSize() => _readCurrentSize();
  
  /// Check if new files can be added without exceeding limit
  Future<StorageCheckResult> canAddFiles(List<AttachmentFile> newFiles) async {
    final currentSize = await calculateCurrentStorageSize();
    int newFilesSize = 0;
    for (final file in newFiles) {
      newFilesSize += file.sizeBytes;
    }
    final projectedSize = currentSize + newFilesSize;
    final availableSpace = maxTotalSize - currentSize;
    
    // Determine level and message
    StorageWarningLevel level;
    String message;
    
    if (projectedSize >= maxTotalSize) {
      level = StorageWarningLevel.error;
      final currentMB = (currentSize / (1024 * 1024)).toStringAsFixed(1);
      message = 'Almacenamiento lleno ($currentMB MB / 40 MB). '
          'Elimine archivos adjuntos antes de agregar nuevos.';
    } else if (projectedSize >= warningThreshold) {
      level = StorageWarningLevel.info;
      final projectedMB = (projectedSize / (1024 * 1024)).toStringAsFixed(1);
      message = 'Almacenamiento: $projectedMB MB / 40 MB usado. '
          'Considere eliminar archivos antiguos.';
    } else {
      level = StorageWarningLevel.none;
      final availableMB = (availableSpace / (1024 * 1024)).toStringAsFixed(1);
      message = '$availableMB MB disponibles';
    }
    
    return StorageCheckResult(
      level: level,
      currentSizeBytes: currentSize,
      projectedSizeBytes: projectedSize,
      availableBytes: availableSpace,
      message: message,
    );
  }
  
  /// Get current warning level without adding files
  Future<StorageWarningLevel> getCurrentWarningLevel() async {
    final currentSize = await calculateCurrentStorageSize();
    
    if (currentSize >= maxTotalSize) {
      return StorageWarningLevel.error;
    } else if (currentSize >= warningThreshold) {
      return StorageWarningLevel.info;
    } else {
      return StorageWarningLevel.none;
    }
  }
}
