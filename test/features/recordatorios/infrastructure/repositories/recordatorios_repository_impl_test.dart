import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';
import 'package:veteproyecto/features/recordatorios/infrastructure/persistence/recordatorios_dao.dart';
import 'package:veteproyecto/features/recordatorios/infrastructure/repositories/recordatorios_repository_impl.dart';

void main() {
  late Directory tempDir;
  late Box<Map> box;
  late RecordatoriosRepositoryImpl repository;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_recordatorios_repo_test_');
    Hive.init(tempDir.path);
  });

  setUp(() async {
    box = await Hive.openBox<Map>(
      'test_recordatorios_repo_${DateTime.now().microsecondsSinceEpoch}',
    );
    repository = RecordatoriosRepositoryImpl(RecordatoriosDao(box));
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
      debugPrint('Warning: no se pudo borrar tempDir (no crítico): $e');
    }
  });

  group('RecordatoriosRepositoryImpl.getConfiguracion', () {
    test('sin datos persistidos devuelve defaults 48 h / 30 días', () async {
      final config = await repository.getConfiguracion();

      expect(config, ConfiguracionRecordatorios.porDefecto);
    });

    test('devuelve la configuración persistida cuando es válida', () async {
      const persistida = ConfiguracionRecordatorios(
        anticipacionTurnosHoras: 24,
        anticipacionSanitariasDias: 10,
        turnosActivos: false,
      );
      await repository.guardarConfiguracion(persistida);

      expect(await repository.getConfiguracion(), persistida);
    });

    test('configuración persistida inválida cae a defaults', () async {
      await box.put('config', {
        'anticipacionTurnosHoras': 0,
        'anticipacionSanitariasDias': 999,
        'turnosActivos': true,
        'sanitariasActivas': true,
      });

      expect(
        await repository.getConfiguracion(),
        ConfiguracionRecordatorios.porDefecto,
      );
    });
  });

  group('RecordatoriosRepositoryImpl.guardarConfiguracion', () {
    test('guardar una configuración inválida conserva la anterior', () async {
      const valida = ConfiguracionRecordatorios(anticipacionTurnosHoras: 24);
      await repository.guardarConfiguracion(valida);

      await repository.guardarConfiguracion(
        const ConfiguracionRecordatorios(anticipacionTurnosHoras: 0),
      );

      expect(await repository.getConfiguracion(), valida);
    });
  });

  group('RecordatoriosRepositoryImpl log de enviados', () {
    test('sin registros getClavesEnviadas devuelve vacío', () async {
      expect(await repository.getClavesEnviadas(), isEmpty);
    });

    test('marcarEnviada agrega la clave al log', () async {
      const clave = 'turno:t1:2026-11-13T10:00:00.000';

      await repository.marcarEnviada(clave, enviadoEn: DateTime(2026, 11, 11, 9));

      expect(await repository.getClavesEnviadas(), {clave});
    });
  });
}
