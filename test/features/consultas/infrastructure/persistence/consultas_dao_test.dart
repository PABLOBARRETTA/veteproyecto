import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/consultas/data/models/consulta_collection.dart';
import 'package:veteproyecto/features/consultas/infrastructure/persistence/consultas_dao.dart';

void main() {
  late Box<Map> box;
  late ConsultasDao dao;
  late Directory tempDir;

  setUpAll(() async {
    // Use temporary directory for tests
    tempDir = await Directory.systemTemp.createTemp('hive_test_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(ConsultaCollectionAdapter());
  });

  setUp(() async {
    // Use in-memory box for testing
    box = await Hive.openBox<Map>(
        'test_consultas_${DateTime.now().millisecondsSinceEpoch}');
    dao = ConsultasDao(box);
  });

  tearDown(() async {
    await box.clear();
    await box.close();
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

  group('ConsultasDao', () {
    test('should create consulta and retrieve by id', () async {
      // Arrange
      final consulta = ConsultaCollection(
        id: 'test-1',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Vacuna',
        veterinario: 'Dr. Smith',
        adjuntos: [],
        estado: 'pendiente',
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );

      // Act
      await dao.create(consulta);
      final retrieved = dao.getById('test-1');

      // Assert
      expect(retrieved, isNotNull);
      expect(retrieved!.id, 'test-1');
      expect(retrieved.mascotaId, 'mascota-1');
      expect(retrieved.motivo, 'Vacuna');
    });

    test('should getByMascotaId return only active consultas sorted DESC',
        () async {
      // Arrange
      final consulta1 = ConsultaCollection(
        id: 'c1',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 5),
        motivo: 'Vacuna 1',
        veterinario: 'Dr. A',
        adjuntos: [],
        estado: 'pendiente',
        activa: true,
        fechaAlta: DateTime(2026, 8, 5),
      );

      final consulta2 = ConsultaCollection(
        id: 'c2',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 6), // MÁS RECIENTE
        motivo: 'Vacuna 2',
        veterinario: 'Dr. B',
        adjuntos: [],
        estado: 'enCurso',
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );

      final consultaInactive = ConsultaCollection(
        id: 'c3',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 7),
        motivo: 'Eliminada',
        veterinario: 'Dr. C',
        adjuntos: [],
        estado: 'finalizada',
        activa: false, // INACTIVA - NO debe aparecer
        fechaAlta: DateTime(2026, 8, 7),
      );

      final consultaOtraMascota = ConsultaCollection(
        id: 'c4',
        mascotaId: 'mascota-2', // OTRA MASCOTA
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Otra mascota',
        veterinario: 'Dr. D',
        adjuntos: [],
        estado: 'pendiente',
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );

      await dao.create(consulta1);
      await dao.create(consulta2);
      await dao.create(consultaInactive);
      await dao.create(consultaOtraMascota);

      // Act
      final result = dao.getByMascotaId('mascota-1');

      // Assert
      expect(result.length, 2); // Solo activas de mascota-1
      expect(result[0].id, 'c2'); // MÁS RECIENTE PRIMERO (DESC)
      expect(result[1].id, 'c1');
    });

    test('should update consulta and persist changes', () async {
      // Arrange
      final consulta = ConsultaCollection(
        id: 'test-1',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Vacuna',
        veterinario: 'Dr. Smith',
        adjuntos: [],
        estado: 'pendiente',
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );

      await dao.create(consulta);

      // Act: Update - create new instance with updated values
      final updatedConsulta = ConsultaCollection(
        id: consulta.id,
        mascotaId: consulta.mascotaId,
        fechaConsulta: consulta.fechaConsulta,
        motivo: consulta.motivo,
        veterinario: consulta.veterinario,
        adjuntos: consulta.adjuntos,
        estado: 'finalizada',
        diagnostico: 'Sano',
        activa: consulta.activa,
        fechaAlta: consulta.fechaAlta,
      );
      await dao.update(updatedConsulta);

      final updated = dao.getById('test-1');

      // Assert
      expect(updated!.estado, 'finalizada');
      expect(updated.diagnostico, 'Sano');
    });

    test('should softDelete set activa=false and fechaBaja=now', () async {
      // Arrange
      final consulta = ConsultaCollection(
        id: 'test-1',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Vacuna',
        veterinario: 'Dr. Smith',
        adjuntos: [],
        estado: 'pendiente',
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );

      await dao.create(consulta);

      // Act
      await dao.softDelete('test-1');

      final deleted = dao.getById('test-1');

      // Assert
      expect(deleted!.activa, false);
      expect(deleted.fechaBaja, isNotNull);
      expect(
          deleted.fechaBaja!.isBefore(DateTime.now().add(Duration(seconds: 1))),
          true);
    });

    test('should preserve fechaVencimientoDesparasitacion on softDelete',
        () async {
      final fechaRefuerzo = DateTime(2027, 2, 10);
      final consulta = ConsultaCollection(
        id: 'test-desparasitacion',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Desparasitación',
        veterinario: 'Dr. Smith',
        adjuntos: [],
        estado: 'finalizada',
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
        tipoEvento: 'desparasitacion',
        productoDesparasitante: 'Antipulgas',
        fechaVencimientoDesparasitacion: fechaRefuerzo,
      );
      await dao.create(consulta);

      await dao.softDelete('test-desparasitacion');

      final deleted = dao.getById('test-desparasitacion');
      expect(deleted!.activa, isFalse);
      expect(deleted.fechaVencimientoDesparasitacion, fechaRefuerzo);
    });

    test('should getAllActivas exclude deleted consultas', () async {
      // Arrange
      final consulta1 = ConsultaCollection(
        id: 'c1',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Vacuna',
        veterinario: 'Dr. A',
        adjuntos: [],
        estado: 'pendiente',
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );

      final consulta2 = ConsultaCollection(
        id: 'c2',
        mascotaId: 'mascota-2',
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Chequeo',
        veterinario: 'Dr. B',
        adjuntos: [],
        estado: 'enCurso',
        activa: false, // INACTIVA
        fechaAlta: DateTime(2026, 8, 6),
      );

      await dao.create(consulta1);
      await dao.create(consulta2);

      // Act
      final activas = dao.getAllActivas();

      // Assert
      expect(activas.length, 1);
      expect(activas[0].id, 'c1');
    });
  });
}
