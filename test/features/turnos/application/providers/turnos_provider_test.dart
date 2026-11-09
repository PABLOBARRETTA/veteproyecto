import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/data/models/lista_espera_entry_collection.dart';
import 'package:veteproyecto/features/turnos/data/models/turno_collection.dart';
import 'package:veteproyecto/features/turnos/data/models/veterinario_collection.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';

void main() {
  late Directory tempDir;
  late ProviderContainer container;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_turnos_provider_test_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(VeterinarioCollectionAdapter());
    Hive.registerAdapter(TurnoCollectionAdapter());
    Hive.registerAdapter(ListaEsperaEntryCollectionAdapter());
  });

  setUp(() async {
    await Hive.openBox('mascotas');
    await Hive.openBox<VeterinarioCollection>('veterinarios');
    await Hive.openBox<TurnoCollection>('turnos');
    await Hive.openBox<ListaEsperaEntryCollection>('lista_espera');
    container = ProviderContainer();
  });

  tearDown(() async {
    container.dispose();
    await Hive.box('mascotas').clear();
    await Hive.box<VeterinarioCollection>('veterinarios').clear();
    await Hive.box<TurnoCollection>('turnos').clear();
    await Hive.box<ListaEsperaEntryCollection>('lista_espera').clear();
    await Hive.box('mascotas').close();
    await Hive.box<VeterinarioCollection>('veterinarios').close();
    await Hive.box<TurnoCollection>('turnos').close();
    await Hive.box<ListaEsperaEntryCollection>('lista_espera').close();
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

  test('resuelve la cadena DAO→repositorio→caso de uso sin errores', () {
    expect(() => container.read(createTurnoUseCaseProvider), returnsNormally);
    expect(() => container.read(rescheduleTurnoUseCaseProvider), returnsNormally);
    expect(() => container.read(cancelTurnoUseCaseProvider), returnsNormally);
    expect(
      () => container.read(promoteListaEsperaEntryUseCaseProvider),
      returnsNormally,
    );
    expect(
      () => container.read(getTurnosByRangoFechaUseCaseProvider),
      returnsNormally,
    );
    expect(
      () => container.read(getPromotableListaEsperaEntriesUseCaseProvider),
      returnsNormally,
    );
  });

  test('selectedVeterinarioIdProvider inicia en null', () {
    expect(container.read(selectedVeterinarioIdProvider), isNull);
  });

  test('selectedDateProvider inicia hoy y puede actualizarse', () {
    final inicial = container.read(selectedDateProvider);
    final hoy = DateTime.now();
    expect(inicial.year, hoy.year);
    expect(inicial.month, hoy.month);
    expect(inicial.day, hoy.day);

    final nuevaFecha = DateTime(2026, 1, 1);
    container.read(selectedDateProvider.notifier).state = nuevaFecha;
    expect(container.read(selectedDateProvider), nuevaFecha);
  });

  test('turnosByRangoFechaProvider para un rango sin turnos devuelve AsyncData([])',
      () async {
    final rango = (
      inicio: DateTime(2026, 1, 1),
      fin: DateTime(2026, 1, 2),
    );
    final resultado = await container.read(turnosByRangoFechaProvider(rango).future);
    expect(resultado, isEmpty);
  });

  test('veterinariosActivosProvider resuelve a AsyncData<List<Veterinario>>',
      () async {
    final resultado = await container.read(veterinariosActivosProvider.future);
    expect(resultado, isA<List<Veterinario>>());
    expect(resultado, isEmpty);
  });
}
