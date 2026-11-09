import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/services/storage_monitor.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';

// Mock DAOs
class MockMascotasDao {
  final List<dynamic> _mascotas = [];
  
  Future<List<dynamic>> getAllActivas() async => _mascotas;
  
  void addMascota(dynamic mascota) => _mascotas.add(mascota);
}

class MockConsultasDao {
  final List<dynamic> _consultas = [];
  
  Future<List<dynamic>> getAllActivas() async => _consultas;
  
  void addConsulta(dynamic consulta) => _consultas.add(consulta);
}

class MockMascota {
  final String? foto;
  MockMascota({this.foto});
}

class MockConsulta {
  final List<String> adjuntos;
  MockConsulta({this.adjuntos = const []});
}

void main() {
  group('StorageMonitor', () {
    late StorageMonitor monitor;
    late MockMascotasDao mascotasDao;
    late MockConsultasDao consultasDao;
    
    setUp(() {
      mascotasDao = MockMascotasDao();
      consultasDao = MockConsultasDao();
      monitor = StorageMonitor(
        mascotasDao: mascotasDao,
        consultasDao: consultasDao,
      );
    });
    
    test('should calculate total storage from mascotas and consultas correctly', () async {
      // Arrange
      mascotasDao.addMascota(MockMascota(foto: 'a' * 1000)); // 1KB
      mascotasDao.addMascota(MockMascota(foto: 'b' * 2000)); // 2KB
      consultasDao.addConsulta(MockConsulta(adjuntos: ['c' * 3000])); // 3KB
      
      // Act
      final size = await monitor.calculateCurrentStorageSize();
      
      // Assert
      expect(size, 6000); // 1KB + 2KB + 3KB
    });
    
    test('should return approved when storage < 35MB', () async {
      // Arrange
      final newFiles = [
        AttachmentFile(
          base64Data: 'test',
          filename: 'test.jpg',
          type: AttachmentType.image,
          sizeBytes: 100000, // 100KB
          uploadedAt: DateTime.now(),
        ),
      ];
      
      // Act
      final result = await monitor.canAddFiles(newFiles);
      
      // Assert
      expect(result.level, StorageWarningLevel.none);
      expect(result.canProceed, true);
    });
    
    test('should return warning when storage 35-40MB', () async {
      // Arrange: Add 36MB of existing storage
      final largeString = 'x' * (36 * 1024 * 1024);
      mascotasDao.addMascota(MockMascota(foto: largeString));
      
      final newFiles = [
        AttachmentFile(
          base64Data: 'test',
          filename: 'test.jpg',
          type: AttachmentType.image,
          sizeBytes: 100000,
          uploadedAt: DateTime.now(),
        ),
      ];
      
      // Act
      final result = await monitor.canAddFiles(newFiles);
      
      // Assert
      expect(result.level, StorageWarningLevel.info);
      expect(result.canProceed, true);
      expect(result.message, contains('MB / 40 MB usado'));
    });
    
    test('should return error when storage >= 40MB', () async {
      // Arrange: Add 39.5MB existing + 1MB new = 40.5MB
      final largeString = 'x' * (39 * 1024 * 1024 + 512 * 1024);
      mascotasDao.addMascota(MockMascota(foto: largeString));
      
      final newFiles = [
        AttachmentFile(
          base64Data: 'test',
          filename: 'test.pdf',
          type: AttachmentType.pdf,
          sizeBytes: 1024 * 1024, // 1MB
          uploadedAt: DateTime.now(),
        ),
      ];
      
      // Act
      final result = await monitor.canAddFiles(newFiles);
      
      // Assert
      expect(result.level, StorageWarningLevel.error);
      expect(result.canProceed, false);
      expect(result.message, contains('Almacenamiento lleno'));
    });
  });
}
