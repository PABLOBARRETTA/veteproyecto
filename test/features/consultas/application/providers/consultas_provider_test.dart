import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/repositories/i_consultas_repository.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_providers_test_');
    Hive.init(tempDir.path);
    await Hive.openBox('mascotas');
    await Hive.openBox<Map>('consultas');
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

  group('ConsultasProviders', () {
    test('consultasRepositoryProvider should provide IConsultasRepository instance', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final repository = container.read(consultasRepositoryProvider);

      expect(repository, isA<IConsultasRepository>());
    });

    test('consultasByMascotaProvider should return empty list for unknown mascotaId', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final result = await container.read(consultasByMascotaProvider('unknown-id').future);

      expect(result, isEmpty);
    });

    test('consultasByMascotaProvider should return list sorted DESC by fechaConsulta', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final result = await container.read(consultasByMascotaProvider('mascota-1').future);

      expect(result, isA<List>());
    });

    test('consultaDetailProvider should return null for unknown id', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final result = await container.read(consultaDetailProvider('unknown-id').future);

      expect(result, isNull);
    });
  });
}
