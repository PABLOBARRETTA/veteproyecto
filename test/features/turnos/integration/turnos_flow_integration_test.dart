import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/core/database/dev_seed.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/data/models/mascotas_table.dart';
import 'package:veteproyecto/features/turnos/data/models/lista_espera_entry_collection.dart';
import 'package:veteproyecto/features/turnos/data/models/turno_collection.dart';
import 'package:veteproyecto/features/turnos/data/models/veterinario_collection.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_estado.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/agenda_page.dart';

ThemeData _testTheme() {
  final colors = VeteColors.dark();
  return ThemeData(
    useMaterial3: true,
    extensions: [colors],
    colorScheme: ColorScheme.dark(
      surface: colors.background,
      primary: colors.primary,
      secondary: colors.accent,
      error: colors.error,
      onPrimary: colors.onPrimary,
      onSurface: colors.textPrimary,
    ),
    appBarTheme: AppBarTheme(backgroundColor: colors.background),
  );
}

const _mascotaId = 'mascota-e2e';
const _mascotaEsperaId = 'mascota-espera-e2e';
const _entryId = 'espera-e2e';
const _motivo = 'Control anual E2E';

/// Cede control al event loop real para que el I/O de Hive complete y recién
/// después settlea en el fake-async zone.
///
/// Igual que `historia_clinica_integration_test.dart`: las escrituras/lecturas
/// de Hive son I/O real y no resuelven dentro del fake-async zone; hay que
/// cederle el control con [WidgetTester.runAsync]. El `pumpAndSettle` va FUERA
/// del `runAsync`: si se ejecuta adentro, el `CircularProgressIndicator` del
/// submit anima indefinidamente porque la continuación del `Future` recién se
/// procesa al volver al fake-async zone, y el settle termina en timeout.
Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 150)),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    await tester.tap(finder);
    await Future<void>.delayed(const Duration(milliseconds: 250));
  });
  await tester.pumpAndSettle();
}

Future<void> _confirmarFechaHoy(WidgetTester tester) async {
  await _tap(tester, find.byKey(const Key('date_picker_field')));
  await _tap(tester, find.text('OK'));
}

/// Setea una hora exacta vía el modo de entrada por teclado del
/// `TimePickerDialog` (mismo helper que `turno_form_page_test.dart`, que
/// fuerza AM para no depender del reloj real del entorno de test).
Future<void> _setearHora(
  WidgetTester tester,
  Key fieldKey,
  String hour,
  String minute,
) async {
  await _tap(tester, find.byKey(fieldKey));
  final keyboardToggle = find.descendant(
    of: find.byType(TimePickerDialog),
    matching: find.byIcon(Icons.keyboard_outlined),
  );
  await _tap(tester, keyboardToggle);
  final textFields = find.descendant(
    of: find.byType(TimePickerDialog),
    matching: find.byType(TextFormField),
  );
  await tester.enterText(textFields.at(0), hour);
  await tester.enterText(textFields.at(1), minute);
  final amButton = find.descendant(
    of: find.byType(TimePickerDialog),
    matching: find.text('AM'),
  );
  if (amButton.evaluate().isNotEmpty) {
    await _tap(tester, amButton.first);
  }
  await _tap(tester, find.text('OK'));
}

Future<void> _completarFormulario(
  WidgetTester tester, {
  required String veterinarioNombre,
}) async {
  await _confirmarFechaHoy(tester);
  await _setearHora(tester, const Key('time_slot_picker_inicio'), '10', '00');
  await _setearHora(tester, const Key('time_slot_picker_fin'), '11', '00');

  await _tap(tester, find.byKey(const Key('veterinario_dropdown')));
  await _tap(tester, find.text(veterinarioNombre).last);

  await _tap(tester, find.byKey(const Key('mascota_selector_tile')));
  await _tap(tester, find.byKey(const Key('mascota_option_$_mascotaId')));

  await tester.enterText(
    find.byKey(const Key('motivo_consulta_input')),
    _motivo,
  );
  await tester.pump();
}

Future<void> _abrirFormulario(WidgetTester tester) async {
  await _tap(tester, find.byKey(const Key('fab_nuevo_turno')));
}

Future<void> _guardar(WidgetTester tester) async {
  await _tap(tester, find.byKey(const Key('btn_guardar_turno')));
}

void main() {
  late Directory tempDir;
  late Box<TurnoCollection> turnosBox;
  late Box<VeterinarioCollection> veterinariosBox;
  late Box<ListaEsperaEntryCollection> listaEsperaBox;
  late Box mascotasBox;
  late String veterinarioId;
  late String veterinarioNombre;

  setUpAll(() async {
    // Directorio de trabajo del test DENTRO del proyecto (no en el TEMP del
    // sistema): el Hive de prueba vive y se destruye acá.
    final base = Directory('build/test_hive_e2e');
    if (base.existsSync()) {
      base.deleteSync(recursive: true);
    }
    base.createSync(recursive: true);
    tempDir = await base.createTemp('turnos_e2e_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(VeterinarioCollectionAdapter());
    Hive.registerAdapter(TurnoCollectionAdapter());
    Hive.registerAdapter(ListaEsperaEntryCollectionAdapter());
  });

  setUp(() async {
    turnosBox = await Hive.openBox<TurnoCollection>('turnos');
    veterinariosBox =
        await Hive.openBox<VeterinarioCollection>('veterinarios');
    listaEsperaBox =
        await Hive.openBox<ListaEsperaEntryCollection>('lista_espera');
    mascotasBox = await Hive.openBox('mascotas');

    // T5.2: reutiliza el helper de seeding de T2.5.2 — al menos 1 veterinario
    // disponible sin UI de alta.
    await seedVeterinariosIfEmpty(veterinariosBox);
    final veterinario = veterinariosBox.values.first;
    veterinarioId = veterinario.id;
    veterinarioNombre = veterinario.nombre;

    await mascotasBox.put(
      _mascotaId,
      MascotaCollection(
        id: _mascotaId,
        nombre: 'Firulais',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: 'prop-1',
      ).toMap(),
    );

    final candidato = ListaEsperaEntry(
      id: _entryId,
      mascotaId: _mascotaEsperaId,
      veterinarioId: veterinarioId,
      motivo: 'Vacuna anual pendiente',
      fechaSolicitud: DateTime(2026, 1, 1),
      estado: ListaEsperaEstado.esperando,
    );
    await listaEsperaBox.put(
      _entryId,
      ListaEsperaEntryCollection.fromEntity(candidato),
    );
  });

  tearDown(() async {
    await turnosBox.clear();
    await turnosBox.close();
    await veterinariosBox.clear();
    await veterinariosBox.close();
    await listaEsperaBox.clear();
    await listaEsperaBox.close();
    await mascotasBox.clear();
    await mascotasBox.close();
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

  Widget wrapAgenda() => ProviderScope(
        child: MaterialApp(
          theme: _testTheme(),
          home: const AgendaPage(),
        ),
      );

  testWidgets(
      'flujo E2E: agendar → rechazar duplicado → cancelar → proponer → promover',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // 1) Agendar un turno vía TurnoFormPage (REQ-001).
    await tester.pumpWidget(wrapAgenda());
    await _settle(tester);
    await _abrirFormulario(tester);
    await _completarFormulario(tester, veterinarioNombre: veterinarioNombre);
    await _guardar(tester);

    expect(turnosBox, hasLength(1));
    final original = turnosBox.values.single;
    expect(original.estado, TurnoEstado.pendiente.name);
    expect(original.veterinarioId, veterinarioId);
    expect(original.mascotaId, _mascotaId);
    expect(original.fechaHoraInicio.hour, 10);
    expect(original.fechaHoraFin.hour, 11);

    // 2) Intentar agendar un duplicado en el mismo horario/veterinario:
    // rechazo visible por solapamiento y sin persistencia (REQ-001 Esc.1.2).
    await _abrirFormulario(tester);
    await _completarFormulario(tester, veterinarioNombre: veterinarioNombre);
    await _guardar(tester);

    expect(find.byKey(const Key('turno_form_error')), findsOneWidget);
    expect(find.textContaining('TurnoOverlapException'), findsOneWidget);
    expect(turnosBox, hasLength(1));
    await tester.pageBack();
    await _settle(tester);

    // 3) Cancelar el turno original vía la UI (REQ-003).
    final cancelarOriginal =
        find.byKey(Key('btn_cancelar_turno_${original.id}'));
    await tester.scrollUntilVisible(
      cancelarOriginal,
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('lista_vista_diaria')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await _tap(tester, cancelarOriginal);

    final cancelado = turnosBox.get(original.id)!;
    expect(cancelado.estado, TurnoEstado.cancelado.name);

    // 4) La propuesta de promoción aparece en ListaEsperaPanel (REQ-006).
    expect(find.byKey(const Key('lista_espera_panel')), findsOneWidget);
    final promoverCandidato = find.byKey(const Key('btn_promover_$_entryId'));
    expect(promoverCandidato, findsOneWidget);
    expect(find.text('Vacuna anual pendiente'), findsOneWidget);

    // 5) Promover con confirmación explícita: se persiste el nuevo Turno y la
    // ListaEsperaEntry queda `promovida` (REQ-007).
    await _tap(tester, promoverCandidato);
    expect(find.byKey(const Key('dialogo_confirmar_promocion')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('btn_confirmar_promocion')));

    expect(find.byKey(const Key('lista_espera_panel')), findsNothing);
    expect(turnosBox, hasLength(2));

    final promovido = turnosBox.values
        .firstWhere((t) => t.mascotaId == _mascotaEsperaId);
    expect(promovido.veterinarioId, veterinarioId);
    expect(promovido.estado, TurnoEstado.pendiente.name);
    expect(promovido.motivo, 'Vacuna anual pendiente');
    expect(promovido.fechaHoraInicio.hour, 10);
    expect(promovido.fechaHoraFin.hour, 11);

    final entryPromovida = listaEsperaBox.get(_entryId)!;
    expect(entryPromovida.estado, ListaEsperaEstado.promovida.name);
  });
}
