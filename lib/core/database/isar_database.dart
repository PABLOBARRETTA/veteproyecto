import 'package:hive_flutter/hive_flutter.dart';
import 'package:veteproyecto/features/turnos/data/models/lista_espera_entry_collection.dart';
import 'package:veteproyecto/features/turnos/data/models/turno_collection.dart';
import 'package:veteproyecto/features/turnos/data/models/veterinario_collection.dart';
import 'package:veteproyecto/features/usuarios/data/models/usuario_collection.dart';

const String databaseName = 'veteproyecto_db';
const bool isDevelopment = bool.fromEnvironment('DEVELOPMENT', defaultValue: true);

Future<void> openHiveDatabase() async {
  await Hive.initFlutter();
  await Hive.openBox('mascotas');
  await Hive.openBox('propietarios');
  await Hive.openBox<Map>('consultas');
  await Hive.openBox<Map>('recordatorios');

  Hive.registerAdapter(VeterinarioCollectionAdapter());
  Hive.registerAdapter(TurnoCollectionAdapter());
  Hive.registerAdapter(ListaEsperaEntryCollectionAdapter());
  Hive.registerAdapter(UsuarioCollectionAdapter());

  await Hive.openBox<VeterinarioCollection>('veterinarios');
  await Hive.openBox<TurnoCollection>('turnos');
  await Hive.openBox<ListaEsperaEntryCollection>('lista_espera');
  await Hive.openBox<UsuarioCollection>('usuarios');

  if (isDevelopment) {
    print('[HiveDatabase] Cajas abiertas correctamente');
  }
}