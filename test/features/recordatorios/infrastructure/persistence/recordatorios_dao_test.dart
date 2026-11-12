import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/recordatorios/data/models/recordatorio_envio_collection.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';
import 'package:veteproyecto/features/recordatorios/infrastructure/persistence/recordatorios_dao.dart';

void main() {
  late Directory tempDir;
  late Box<Map> box;
  late RecordatoriosDao dao;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_recordatorios_dao_test_');
    Hive.init(tempDir.path);
  });

  setUp(() async {
    box = await Hive.openBox<Map>(
      'test_recordatorios_${DateTime.now().microsecondsSinceEpoch}',
    );
    dao = RecordatoriosDao(box);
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

  group('RecordatoriosDao.getConfig / upsertConfig', () {
    test('getConfig devuelve null cuando no hay configuración persistida', () {
      expect(dao.getConfig(), isNull);
    });

    test('upsertConfig persiste y recupera todos los campos', () async {
      const config = ConfiguracionRecordatorios(
        anticipacionTurnosHoras: 24,
        anticipacionSanitariasDias: 15,
        turnosActivos: false,
        sanitariasActivas: true,
      );

      await dao.upsertConfig(config);

      expect(dao.getConfig(), config);
    });

    test('upsertConfig sobreescribe la configuración anterior', () async {
      await dao.upsertConfig(
        const ConfiguracionRecordatorios(anticipacionTurnosHoras: 12),
      );
      await dao.upsertConfig(
        const ConfiguracionRecordatorios(anticipacionTurnosHoras: 72),
      );

      expect(dao.getConfig()!.anticipacionTurnosHoras, 72);
    });

    test('getConfig aplica defaults ante datos parciales', () async {
      await box.put('config', {'anticipacionTurnosHoras': 24});

      final config = dao.getConfig();

      expect(config, isNotNull);
      expect(config!.anticipacionTurnosHoras, 24);
      expect(
        config.anticipacionSanitariasDias,
        ConfiguracionRecordatorios.anticipacionSanitariasDiasDefault,
      );
      expect(config.turnosActivos, isTrue);
      expect(config.sanitariasActivas, isTrue);
    });
  });

  group('RecordatoriosDao.getEnviados / upsert', () {
    test('getEnviados devuelve vacío cuando no hay registros', () {
      expect(dao.getEnviados(), isEmpty);
    });

    test('upsert agrega la clave de negocio al log', () async {
      await dao.upsert(
        RecordatorioEnvioCollection(
          clave: 'turno:t1:2026-11-13T10:00:00.000',
          enviadoEn: DateTime(2026, 11, 11, 9),
        ),
      );

      expect(dao.getEnviados(), contains('turno:t1:2026-11-13T10:00:00.000'));
    });

    test('getEnviados acumula claves de varios registros', () async {
      await dao.upsert(
        RecordatorioEnvioCollection(
          clave: 'turno:t1:2026-11-13T10:00:00.000',
          enviadoEn: DateTime(2026, 11, 11, 9),
        ),
      );
      await dao.upsert(
        RecordatorioEnvioCollection(
          clave: 'vacunacion:m1:2026-12-01T00:00:00.000',
          enviadoEn: DateTime(2026, 11, 11, 10),
        ),
      );

      expect(dao.getEnviados(), {
        'turno:t1:2026-11-13T10:00:00.000',
        'vacunacion:m1:2026-12-01T00:00:00.000',
      });
    });

    test('upsert es idempotente para la misma clave', () async {
      final clave = 'turno:t1:2026-11-13T10:00:00.000';
      await dao.upsert(
        RecordatorioEnvioCollection(
          clave: clave,
          enviadoEn: DateTime(2026, 11, 11, 9),
        ),
      );
      await dao.upsert(
        RecordatorioEnvioCollection(
          clave: clave,
          enviadoEn: DateTime(2026, 11, 11, 12),
        ),
      );

      expect(dao.getEnviados(), {clave});
    });

    test('la clave config no se mezcla con el log de enviados', () async {
      await dao.upsertConfig(const ConfiguracionRecordatorios());

      expect(dao.getEnviados(), isEmpty);
    });
  });
}
