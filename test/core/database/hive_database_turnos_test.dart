import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:veteproyecto/core/database/isar_database.dart';
import 'package:veteproyecto/features/turnos/data/models/lista_espera_entry_collection.dart';

/// Redirige getApplicationDocumentsPath() hacia un tempDir, evitando el
/// canal de plataforma real que Hive.initFlutter() invoca por detrás.
class _FakePathProviderPlatform extends PathProviderPlatform {
  _FakePathProviderPlatform(this.path);
  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_wiring_test_');
    PathProviderPlatform.instance = _FakePathProviderPlatform(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'openHiveDatabase registra adapters 6/7 y abre solo las cajas aún vivas',
    () async {
      await openHiveDatabase();

      expect(Hive.isAdapterRegistered(6), isTrue);
      expect(Hive.isAdapterRegistered(7), isFalse);

      expect(
        Hive.box<ListaEsperaEntryCollection>('lista_espera'),
        isA<Box<ListaEsperaEntryCollection>>(),
      );
      expect(Hive.isBoxOpen('usuarios'), isFalse);
      expect(Hive.isBoxOpen('consultas'), isFalse);
      expect(Hive.box<Map>('recordatorios'), isA<Box<Map>>());
      expect(Hive.isBoxOpen('mascotas'), isFalse);
      expect(Hive.isBoxOpen('propietarios'), isFalse);
      expect(Hive.isBoxOpen('turnos'), isFalse);
      expect(Hive.isBoxOpen('veterinarios'), isFalse);
    },
  );
}
