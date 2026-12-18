import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:veteproyecto/features/turnos/data/models/lista_espera_entry_collection.dart';

const String databaseName = 'veteproyecto_db';
const bool isDevelopment = bool.fromEnvironment('DEVELOPMENT', defaultValue: true);

Future<void> openHiveDatabase() async {
  await Hive.initFlutter();
  await Hive.openBox<Map>('recordatorios');
  await Hive.openBox<Map>('configuracion');

  Hive.registerAdapter(ListaEsperaEntryCollectionAdapter());

  await Hive.openBox<ListaEsperaEntryCollection>('lista_espera');

  if (isDevelopment) {
    debugPrint('[HiveDatabase] Cajas abiertas correctamente');
  }
}
