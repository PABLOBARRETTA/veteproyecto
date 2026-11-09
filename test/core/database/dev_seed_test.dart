import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/core/database/dev_seed.dart';
import 'package:veteproyecto/features/turnos/data/models/veterinario_collection.dart';

void main() {
  late Box<VeterinarioCollection> box;
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_dev_seed_test_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(VeterinarioCollectionAdapter());
  });

  setUp(() async {
    box = await Hive.openBox<VeterinarioCollection>(
      'test_dev_seed_${DateTime.now().microsecondsSinceEpoch}',
    );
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

  test('inserta entre 2 y 3 VeterinarioCollection de ejemplo si la caja está vacía', () async {
    expect(box.isEmpty, isTrue);

    await seedVeterinariosIfEmpty(box);

    expect(box.length, inInclusiveRange(2, 3));
    expect(box.values.every((v) => v.nombre.trim().isNotEmpty), isTrue);
  });

  test('es idempotente: correrlo dos veces seguidas no duplica registros', () async {
    await seedVeterinariosIfEmpty(box);
    final countAfterFirstRun = box.length;

    await seedVeterinariosIfEmpty(box);
    final countAfterSecondRun = box.length;

    expect(countAfterSecondRun, equals(countAfterFirstRun));
  });

  test('no inserta nada si la caja ya tiene datos', () async {
    final existing = VeterinarioCollection(
      id: 'existing-id',
      nombre: 'Dr. Existente',
      activo: true,
      fechaAlta: DateTime(2026, 1, 1),
    );
    await box.put(existing.id, existing);

    await seedVeterinariosIfEmpty(box);

    expect(box.length, equals(1));
    expect(box.values.first.id, equals('existing-id'));
  });
}
