import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:veteproyecto/core/database/isar_database.dart';
import 'package:veteproyecto/features/turnos/data/models/lista_espera_entry_collection.dart';
import 'package:veteproyecto/features/turnos/data/models/turno_collection.dart';
import 'package:veteproyecto/features/turnos/data/models/veterinario_collection.dart';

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
    tempDir = await Directory.systemTemp.createTemp('hive_turnos_wiring_test_');
    PathProviderPlatform.instance = _FakePathProviderPlatform(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'openHiveDatabase registra adapters 4/5/6 y abre cajas tipadas veterinarios/turnos/lista_espera',
    () async {
      await openHiveDatabase();

      expect(Hive.isAdapterRegistered(4), isTrue);
      expect(Hive.isAdapterRegistered(5), isTrue);
      expect(Hive.isAdapterRegistered(6), isTrue);

      expect(
        Hive.box<VeterinarioCollection>('veterinarios'),
        isA<Box<VeterinarioCollection>>(),
      );
      expect(Hive.box<TurnoCollection>('turnos'), isA<Box<TurnoCollection>>());
      expect(
        Hive.box<ListaEsperaEntryCollection>('lista_espera'),
        isA<Box<ListaEsperaEntryCollection>>(),
      );
    },
  );
}
