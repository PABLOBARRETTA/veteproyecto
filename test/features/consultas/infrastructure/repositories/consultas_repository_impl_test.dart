import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/core/services/storage_monitor.dart';
import 'package:veteproyecto/features/consultas/data/models/consulta_collection.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/infrastructure/persistence/consultas_dao.dart';
import 'package:veteproyecto/features/consultas/infrastructure/repositories/consultas_repository_impl.dart';
import 'package:veteproyecto/features/mascotas/data/datasources/mascotas_dao.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/data/models/mascotas_table.dart';

void main() {
  late ConsultasRepositoryImpl repository;
  late ConsultasDao consultasDao;
  late MascotasDao mascotasDao;
  late StorageMonitor storageMonitor;
  late Box<Map> consultasBox;
  late Box mascotasBox;  // Open without type parameter to match MascotasDao
  late Directory tempDir;
  
  setUpAll(() async {
    // Use temporary directory for tests
    tempDir = await Directory.systemTemp.createTemp('hive_test_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(ConsultaCollectionAdapter());
  });
  
  setUp(() async {
    consultasBox = await Hive.openBox<Map>('test_consultas_${DateTime.now().millisecondsSinceEpoch}');
    mascotasBox = await Hive.openBox('mascotas');  // Match MascotasDao's untyped box
    
    consultasDao = ConsultasDao(consultasBox);
    mascotasDao = MascotasDao();
    storageMonitor = StorageMonitor(
      mascotasDao: mascotasDao,
      consultasDao: consultasDao,
    );
    
    repository = ConsultasRepositoryImpl(
      consultasDao,
      mascotasDao,
      storageMonitor,
    );
  });
  
  tearDown(() async {
    await consultasBox.clear();
    await consultasBox.close();
    await mascotasBox.clear();
    await mascotasBox.close();
  });
  
  tearDownAll(() async {
    await Hive.close();
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      await tempDir.delete(recursive: true);
    } catch (e) {
      // Windows a veces no libera el handle a tiempo; no debe fallar el test por esto
      debugPrint('Warning: no se pudo borrar tempDir (no crítico): $e');
    }
  });
  
  group('ConsultasRepositoryImpl', () {
    test('should throw exception when creating consulta with invalid mascotaId', () async {
      // Arrange: NO mascota in database
      final consulta = Consulta(
        id: 'test-1',
        mascotaId: 'invalid-id',  // DOES NOT EXIST
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Vacuna',
        veterinario: 'Dr. Smith',
        adjuntos: [],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );
      
      // Act & Assert
      expect(
        () => repository.create(consulta),
        throwsA(isA<Exception>()),
      );
    });
    
    test('should reject create when storage exceeds 40MB', () async {
      // Arrange: Create valid mascota with large foto (39MB)
      final mascotasBox = Hive.box('mascotas');
      final mascota = MascotaCollection(
        id: 'mascota-1',
        nombre: 'Firulais',
        propietarioId: 'prop-1',
        sexo: Sexo.macho,
        especie: Especie.perro,
        raza: 'Labrador',
        foto: 'x' * (39 * 1024 * 1024),  // 39MB existing storage
      );
      
      await mascotasBox.put('mascota-1', mascota.toMap());
      
      // Create consulta with 2MB adjunto → would exceed 40MB
      final largeBase64 = 'x' * (2 * 1024 * 1024);
      final consulta = Consulta(
        id: 'test-1',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Vacuna',
        veterinario: 'Dr. Smith',
        adjuntos: [largeBase64],  // 2MB
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );
      
      // Act & Assert
      expect(
        () => repository.create(consulta),
        throwsA(isA<Exception>()),
      );
    });
    
    test('should create consulta successfully when mascotaId valid and storage OK', () async {
      // Arrange: Create valid mascota
      final mascotasBox = Hive.box('mascotas');
      final mascota = MascotaCollection(
        id: 'mascota-1',
        nombre: 'Firulais',
        propietarioId: 'prop-1',
        sexo: Sexo.macho,
        especie: Especie.perro,
        raza: 'Labrador',
        foto: null,
      );
      
      await mascotasBox.put('mascota-1', mascota.toMap());
      
      final consulta = Consulta(
        id: 'test-1',
        mascotaId: 'mascota-1',  // VALID
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Vacuna',
        veterinario: 'Dr. Smith',
        adjuntos: [],  // NO storage issue
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );
      
      // Act
      await repository.create(consulta);
      
      // Assert
      final retrieved = await repository.getById('test-1');
      expect(retrieved, isNotNull);
      expect(retrieved!.mascotaId, 'mascota-1');
      expect(retrieved.motivo, 'Vacuna');
    });
  });
}
