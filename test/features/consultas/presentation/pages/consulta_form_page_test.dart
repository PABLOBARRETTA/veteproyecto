import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/core/presentation/widgets/vete_file_picker.dart';
import 'package:veteproyecto/core/services/storage_monitor.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_form_page.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/data/models/mascotas_table.dart';

Widget _buildPage({String mascotaId = 'mascota-1', Consulta? existing}) {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      home: ConsultaFormPage(mascotaId: mascotaId, existingConsulta: existing),
    ),
  );
}

class _FakeStorageMonitor extends StorageMonitor {
  final StorageCheckResult fixedResult;
  _FakeStorageMonitor(this.fixedResult)
      : super(mascotasDao: Object(), consultasDao: Object());

  @override
  Future<StorageCheckResult> canAddFiles(List<AttachmentFile> newFiles) async =>
      fixedResult;
}

Widget _buildPageWithStorage(
  StorageCheckResult result, {
  String mascotaId = 'mascota-1',
  Consulta? existing,
}) {
  return ProviderScope(
    overrides: [
      storageMonitorProvider.overrideWithValue(_FakeStorageMonitor(result)),
    ],
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      home: ConsultaFormPage(mascotaId: mascotaId, existingConsulta: existing),
    ),
  );
}

/// Scrolls the button into view, then taps it.
///
/// The tap + settle is wrapped in [WidgetTester.runAsync] because
/// `_guardar()` performs real (unmocked) Hive I/O via the real
/// `consultasRepositoryProvider`/`storageMonitorProvider`; without
/// `runAsync`, that real I/O never resolves inside the fake-async test
/// zone and dangling operations keep the process alive after the suite
/// finishes (root cause of the tearDownAll hang on Windows).
Future<void> _tapGuardar(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpAndSettle();

  final btn = find.byKey(const Key('btn_guardar'));
  await tester.ensureVisible(btn);
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    await tester.tap(btn);
    await tester.pumpAndSettle();
  });
}

void main() {
  late Directory tempDir;

  setUpAll(() async {
    // Deshabilitar descarga de fuentes en tests (evita hangs por red).
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('hive_consulta_form_test_');
    Hive.init(tempDir.path);
    final mascotasBox = await Hive.openBox('mascotas');
    await Hive.openBox<Map>('consultas');

    final mascota = MascotaCollection(
      id: 'mascota-1',
      nombre: 'Firulais',
      propietarioId: 'prop-1',
      sexo: Sexo.macho,
      especie: Especie.perro,
    );
    await mascotasBox.put('mascota-1', mascota.toMap());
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

  group('ConsultaFormPage', () {
    // ─── Tests 1-2: Title modes ───────────────────────────────────────────

    testWidgets('should show title Nueva Consulta in create mode',
        (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();
      expect(find.text('Nueva Consulta'), findsOneWidget);
    });

    testWidgets('should show title Editar Consulta in edit mode',
        (tester) async {
      final existing = Consulta(
        id: 'consulta-1',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Control',
        veterinario: 'Dr. López',
        adjuntos: const [],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );
      await tester.pumpWidget(_buildPage(existing: existing));
      await tester.pumpAndSettle();
      expect(find.text('Editar Consulta'), findsOneWidget);
    });

    // ─── Tests 3-5: Motivo validation ────────────────────────────────────

    testWidgets('should show validation error when motivo is empty',
        (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();
      await _tapGuardar(tester);
      expect(find.text('El motivo es requerido'), findsOneWidget);
    });

    testWidgets(
        'should show validation error when motivo has less than 3 chars',
        (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('field_motivo')), 'AB');
      await _tapGuardar(tester);
      expect(find.text('Mínimo 3 caracteres'), findsOneWidget);
    });

    testWidgets('should show validation error when motivo is only whitespace',
        (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('field_motivo')), '   ');
      await _tapGuardar(tester);
      expect(find.text('El motivo es requerido'), findsOneWidget);
    });

    // ─── Tests 6-7: Veterinario validation ──────────────────────────────

    testWidgets('should show validation error when veterinario is empty',
        (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Control anual');
      await _tapGuardar(tester);
      expect(find.text('El veterinario es requerido'), findsOneWidget);
    });

    testWidgets(
        'should show validation error when veterinario has less than 2 chars',
        (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Control anual');
      await tester.enterText(find.byKey(const Key('field_veterinario')), 'A');
      await _tapGuardar(tester);
      expect(find.text('Mínimo 2 caracteres'), findsOneWidget);
    });

    // ─── Test 8: Field presence ──────────────────────────────────────────

    testWidgets('should render all required form fields', (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('field_motivo')), findsOneWidget);
      expect(find.byKey(const Key('field_veterinario')), findsOneWidget);
      expect(find.byKey(const Key('field_estado')), findsOneWidget);
      expect(find.byKey(const Key('btn_guardar')), findsOneWidget);
    });

    // ─── Test 9: Valid form ──────────────────────────────────────────────

    testWidgets('should not show errors when form is valid', (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Control anual');
      await tester.enterText(
          find.byKey(const Key('field_veterinario')), 'Dr. García');
      await _tapGuardar(tester);
      expect(find.text('El motivo es requerido'), findsNothing);
      expect(find.text('Mínimo 3 caracteres'), findsNothing);
      expect(find.text('El veterinario es requerido'), findsNothing);
      expect(find.text('Mínimo 2 caracteres'), findsNothing);
    });
  });

  group('ConsultaFormPage soft-lock', () {
    Consulta finalizada() => Consulta(
          id: 'consulta-1',
          mascotaId: 'mascota-1',
          fechaConsulta: DateTime(2026, 8, 6),
          motivo: 'Control',
          veterinario: 'Dr. López',
          diagnostico: 'Sano',
          tratamiento: 'Ninguno',
          sintomas: 'Ninguno',
          adjuntos: const [],
          estado: ConsultaEstado.finalizada,
          activa: true,
          fechaAlta: DateTime(2026, 8, 6),
        );

    testWidgets('should disable diagnostic fields when estado=finalizada',
        (tester) async {
      await tester.pumpWidget(_buildPage(existing: finalizada()));
      await tester.pumpAndSettle();

      final diagnosticoField = tester
          .widget<TextFormField>(find.byKey(const Key('field_diagnostico')));
      final tratamientoField = tester
          .widget<TextFormField>(find.byKey(const Key('field_tratamiento')));
      final sintomasField =
          tester.widget<TextFormField>(find.byKey(const Key('field_sintomas')));
      final veterinarioField = tester
          .widget<TextFormField>(find.byKey(const Key('field_veterinario')));

      expect(diagnosticoField.enabled, isFalse);
      expect(tratamientoField.enabled, isFalse);
      expect(sintomasField.enabled, isFalse);
      expect(veterinarioField.enabled, isFalse);
    });

    testWidgets('should enable observaciones field when estado=finalizada',
        (tester) async {
      await tester.pumpWidget(_buildPage(existing: finalizada()));
      await tester.pumpAndSettle();

      final observacionesField = tester
          .widget<TextFormField>(find.byKey(const Key('field_observaciones')));
      expect(observacionesField.enabled, isTrue);

      final motivoField =
          tester.widget<TextFormField>(find.byKey(const Key('field_motivo')));
      expect(motivoField.enabled, isTrue);
    });

    testWidgets('should show tooltip explaining soft-lock on disabled fields',
        (tester) async {
      await tester.pumpWidget(_buildPage(existing: finalizada()));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Campo bloqueado en consultas finalizadas'),
          findsWidgets);
    });

    testWidgets('should disable VeteFilePicker when estado=finalizada',
        (tester) async {
      await tester.pumpWidget(_buildPage(existing: finalizada()));
      await tester.pumpAndSettle();

      final filePicker =
          tester.widget<VeteFilePicker>(find.byType(VeteFilePicker));
      expect(filePicker.enabled, isFalse);
    });

    testWidgets(
        'should show fechaConsulta field disabled when estado=finalizada',
        (tester) async {
      await tester.pumpWidget(_buildPage(existing: finalizada()));
      await tester.pumpAndSettle();

      final field =
          tester.widget<InkWell>(find.byKey(const Key('field_fecha_consulta')));
      expect(field.onTap, isNull);
    });

    testWidgets('should show proximaCita field enabled when estado=finalizada',
        (tester) async {
      await tester.pumpWidget(_buildPage(existing: finalizada()));
      await tester.pumpAndSettle();

      final field =
          tester.widget<InkWell>(find.byKey(const Key('field_proxima_cita')));
      expect(field.onTap, isNotNull);
    });
  });

  group('ConsultaFormPage tipo de evento (REQ-021)', () {
    Future<void> selectTipo(WidgetTester tester, String label) async {
      await tester.tap(find.byKey(const Key('field_tipo_evento')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    Map<String, dynamic> savedByMotivo(String motivo) {
      final box = Hive.box<Map>('consultas');
      return box.values
          .map((e) => Map<String, dynamic>.from(e))
          .firstWhere((m) => m['motivo'] == motivo);
    }

    testWidgets('should persist selected tipoEvento and conditional fields',
        (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();

      await selectTipo(tester, 'Vacunación');
      expect(find.byKey(const Key('tipo_evento_badge')), findsOneWidget);

      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Vacuna anual');
      await tester.enterText(
          find.byKey(const Key('field_veterinario')), 'Dr. García');
      await tester.enterText(
          find.byKey(const Key('field_lote_vacuna')), 'L-2026-42');
      await _tapGuardar(tester);

      final saved = savedByMotivo('Vacuna anual');
      expect(saved['tipoEvento'], 'vacunacion');
      expect(saved['loteVacuna'], 'L-2026-42');
    });

    testWidgets('should default to consulta_general when no tipo selected',
        (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();

      // Dropdown seleccionado + badge muestran el default
      expect(find.text('Consulta General'), findsNWidgets(2));

      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Control sin tipo');
      await tester.enterText(
          find.byKey(const Key('field_veterinario')), 'Dr. García');
      await _tapGuardar(tester);

      final saved = savedByMotivo('Control sin tipo');
      expect(saved['tipoEvento'], 'consultaGeneral');
    });

    testWidgets('should disable tipoEvento selector when estado=finalizada',
        (tester) async {
      final existing = Consulta(
        id: 'consulta-locked',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Control',
        veterinario: 'Dr. López',
        adjuntos: const [],
        estado: ConsultaEstado.finalizada,
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
        tipoEvento: TipoEvento.vacunacion,
        loteVacuna: 'L-OLD',
      );
      await tester.pumpWidget(_buildPage(existing: existing));
      await tester.pumpAndSettle();

      final dropdown = tester.widget<DropdownButtonFormField<TipoEvento>>(
          find.byKey(const Key('field_tipo_evento')));
      expect(dropdown.onChanged, isNull,
          reason: 'tipoEvento bloqueado como el soft-lock existente');

      final lote = tester
          .widget<TextFormField>(find.byKey(const Key('field_lote_vacuna')));
      expect(lote.enabled, isFalse);

      final fechaVenc = tester.widget<InkWell>(
          find.byKey(const Key('field_fecha_vencimiento_vacuna')));
      expect(fechaVenc.onTap, isNull);
    });

    testWidgets('should show conditional fields per tipo and clear on switch',
        (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();

      // Default: sin campos condicionales
      expect(find.byKey(const Key('field_lote_vacuna')), findsNothing);
      expect(find.byKey(const Key('field_fecha_vencimiento_vacuna')),
          findsNothing);
      expect(find.byKey(const Key('field_protocolo_anestesia')), findsNothing);
      expect(
          find.byKey(const Key('field_producto_desparasitante')), findsNothing);

      await selectTipo(tester, 'Vacunación');
      expect(find.byKey(const Key('field_lote_vacuna')), findsOneWidget);
      expect(find.byKey(const Key('field_fecha_vencimiento_vacuna')),
          findsOneWidget);
      await tester.enterText(
          find.byKey(const Key('field_lote_vacuna')), 'L-TEMP');

      await selectTipo(tester, 'Cirugía');
      expect(find.byKey(const Key('field_lote_vacuna')), findsNothing);
      expect(
          find.byKey(const Key('field_protocolo_anestesia')), findsOneWidget);

      await selectTipo(tester, 'Desparasitación');
      expect(find.byKey(const Key('field_protocolo_anestesia')), findsNothing);
      expect(find.byKey(const Key('field_producto_desparasitante')),
          findsOneWidget);

      // Al volver a vacunación el lote del tipo anterior quedó limpio
      await selectTipo(tester, 'Vacunación');
      expect(
          tester
              .widget<TextFormField>(find.byKey(const Key('field_lote_vacuna')))
              .controller!
              .text,
          isEmpty);
    });

    testWidgets('should show nombreVacuna field only for vacunacion',
        (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('field_nombre_vacuna')), findsNothing);

      await selectTipo(tester, 'Vacunación');
      expect(find.byKey(const Key('field_nombre_vacuna')), findsOneWidget);

      await tester.enterText(
          find.byKey(const Key('field_nombre_vacuna')), 'Rabia');

      await selectTipo(tester, 'Cirugía');
      expect(find.byKey(const Key('field_nombre_vacuna')), findsNothing);

      await selectTipo(tester, 'Vacunación');
      expect(
          tester
              .widget<TextFormField>(
                  find.byKey(const Key('field_nombre_vacuna')))
              .controller!
              .text,
          isEmpty);
    });

    testWidgets('should persist nombreVacuna on create', (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();

      await selectTipo(tester, 'Vacunación');
      await tester.enterText(
          find.byKey(const Key('field_nombre_vacuna')), 'Rabia');
      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Vacuna con nombre');
      await tester.enterText(
          find.byKey(const Key('field_veterinario')), 'Dr. García');
      await _tapGuardar(tester);

      final saved = savedByMotivo('Vacuna con nombre');
      expect(saved['nombreVacuna'], 'Rabia');
    });

    testWidgets('should load nombreVacuna in edit mode', (tester) async {
      final existing = Consulta(
        id: 'consulta-vacuna',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Vacuna anual',
        veterinario: 'Dr. López',
        adjuntos: const [],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
        tipoEvento: TipoEvento.vacunacion,
        nombreVacuna: 'Rabia',
      );
      await tester.pumpWidget(_buildPage(existing: existing));
      await tester.pumpAndSettle();

      expect(
          tester
              .widget<TextFormField>(
                  find.byKey(const Key('field_nombre_vacuna')))
              .controller!
              .text,
          'Rabia');
    });
  });

  group('ConsultaFormPage vacunación validaciones (REQ-044)', () {
    Future<void> selectTipo(WidgetTester tester, String label) async {
      await tester.tap(find.byKey(const Key('field_tipo_evento')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    Map<String, dynamic> savedByMotivo(String motivo) {
      final box = Hive.box<Map>('consultas');
      return box.values
          .map((e) => Map<String, dynamic>.from(e))
          .firstWhere((m) => m['motivo'] == motivo);
    }

    testWidgets('should reject nombre de vacuna longer than 100 chars',
        (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();

      await selectTipo(tester, 'Vacunación');
      await tester.enterText(
          find.byKey(const Key('field_nombre_vacuna')), 'A' * 101);
      await _tapGuardar(tester);

      expect(find.text('Máximo 100 caracteres'), findsOneWidget);
    });

    testWidgets('should reject lote longer than 100 chars', (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();

      await selectTipo(tester, 'Vacunación');
      await tester.enterText(
          find.byKey(const Key('field_lote_vacuna')), 'B' * 101);
      await _tapGuardar(tester);

      expect(find.text('Máximo 100 caracteres'), findsOneWidget);
    });

    testWidgets('should reject proxima dosis not after fecha de consulta',
        (tester) async {
      final fecha = DateTime(2026, 8, 6);
      final existing = Consulta(
        id: 'consulta-vacuna-invalida',
        mascotaId: 'mascota-1',
        fechaConsulta: fecha,
        motivo: 'Vacuna inválida',
        veterinario: 'Dr. López',
        adjuntos: const [],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: fecha,
        tipoEvento: TipoEvento.vacunacion,
        fechaVencimientoVacuna: fecha,
      );
      await tester.pumpWidget(_buildPage(existing: existing));
      await tester.pumpAndSettle();

      await _tapGuardar(tester);

      expect(find.text('Debe ser posterior a la fecha de consulta'),
          findsOneWidget);
    });

    testWidgets('should persist proxima dosis after fecha de consulta',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();

      await selectTipo(tester, 'Vacunación');
      final field =
          find.byKey(const Key('field_fecha_vencimiento_vacuna'));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Vacuna con próxima dosis');
      await tester.enterText(
          find.byKey(const Key('field_veterinario')), 'Dr. García');
      await _tapGuardar(tester);

      final saved = savedByMotivo('Vacuna con próxima dosis');
      final persisted = saved['fechaVencimientoVacuna'] as String?;
      final expectedDay = DateTime.now().add(const Duration(days: 1));

      expect(persisted, isNotNull);
      final parsed = DateTime.parse(persisted!);
      expect(parsed.year, expectedDay.year);
      expect(parsed.month, expectedDay.month);
      expect(parsed.day, expectedDay.day);
    });
  });

  group('ConsultaFormPage date pickers', () {
    testWidgets(
        'should update fechaConsulta when date picker selection changes',
        (tester) async {
      final existing = Consulta(
        id: 'consulta-1',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Control',
        veterinario: 'Dr. López',
        adjuntos: const [],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );
      await tester.pumpWidget(_buildPage(existing: existing));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('field_fecha_consulta')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('15'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('15/08/2026'), findsOneWidget);
    });

    testWidgets('should allow clearing proximaCita via clear button',
        (tester) async {
      final existing = Consulta(
        id: 'consulta-1',
        mascotaId: 'mascota-1',
        fechaConsulta: DateTime(2026, 8, 6),
        motivo: 'Control',
        veterinario: 'Dr. López',
        proximaCita: DateTime(2026, 10, 1),
        adjuntos: const [],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
      );

      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildPage(existing: existing));
      await tester.pumpAndSettle();

      expect(find.text('01/10/2026'), findsOneWidget);

      final btn = find.byKey(const Key('btn_clear_proxima_cita'));
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();
      await tester.tap(btn);
      await tester.pumpAndSettle();

      expect(find.text('Sin definir'), findsOneWidget);
    });
  });

  group('ConsultaFormPage desparasitación (REQ-011)', () {
    Future<void> selectTipo(WidgetTester tester, String label) async {
      await tester.tap(find.byKey(const Key('field_tipo_evento')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    Map<String, dynamic> savedByMotivo(String motivo) {
      final box = Hive.box<Map>('consultas');
      return box.values
          .map((e) => Map<String, dynamic>.from(e))
          .firstWhere((m) => m['motivo'] == motivo);
    }

    Consulta desparasitacion({
      String id = 'consulta-desparasitacion',
      String motivo = 'Desparasitación anual',
      required DateTime fechaConsulta,
      DateTime? fechaVencimientoDesparasitacion,
    }) {
      return Consulta(
        id: id,
        mascotaId: 'mascota-1',
        fechaConsulta: fechaConsulta,
        motivo: motivo,
        veterinario: 'Dr. López',
        adjuntos: const [],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 8, 6),
        tipoEvento: TipoEvento.desparasitacion,
        productoDesparasitante: 'Antipulgas',
        fechaVencimientoDesparasitacion: fechaVencimientoDesparasitacion,
      );
    }

    testWidgets('should show refuerzo field only for desparasitacion',
        (tester) async {
      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('field_fecha_vencimiento_desparasitacion')),
          findsNothing);

      await selectTipo(tester, 'Desparasitación');
      expect(find.byKey(const Key('field_fecha_vencimiento_desparasitacion')),
          findsOneWidget);
    });

    testWidgets('should persist refuerzo date on create', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildPage());
      await tester.pumpAndSettle();

      await selectTipo(tester, 'Desparasitación');

      final field =
          find.byKey(const Key('field_fecha_vencimiento_desparasitacion'));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Desparasitación nueva');
      await tester.enterText(
          find.byKey(const Key('field_veterinario')), 'Dr. García');
      await _tapGuardar(tester);

      final saved = savedByMotivo('Desparasitación nueva');
      final persisted = saved['fechaVencimientoDesparasitacion'] as String?;
      final expectedDay = DateTime.now().add(const Duration(days: 1));

      expect(persisted, isNotNull);
      final parsed = DateTime.parse(persisted!);
      expect(parsed.year, expectedDay.year);
      expect(parsed.month, expectedDay.month);
      expect(parsed.day, expectedDay.day);
    });

    testWidgets('should reject refuerzo not after fechaConsulta',
        (tester) async {
      final fecha = DateTime(2026, 8, 6);
      await tester.pumpWidget(_buildPage(
        existing: desparasitacion(
          id: 'consulta-invalida',
          motivo: 'Desparasitación inválida',
          fechaConsulta: fecha,
          fechaVencimientoDesparasitacion: fecha,
        ),
      ));
      await tester.pumpAndSettle();

      await _tapGuardar(tester);

      expect(find.text('Debe ser posterior a la fecha de consulta'),
          findsOneWidget);
    });

    testWidgets('should not persist refuerzo when tipoEvento changes',
        (tester) async {
      await tester.pumpWidget(_buildPage(
        existing: desparasitacion(
          id: 'consulta-cambia-tipo',
          motivo: 'Desparasitación cambiada',
          fechaConsulta: DateTime(2026, 8, 6),
          fechaVencimientoDesparasitacion: DateTime(2027, 2, 10),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('field_fecha_vencimiento_desparasitacion')),
          findsOneWidget);

      await selectTipo(tester, 'Vacunación');
      expect(find.byKey(const Key('field_fecha_vencimiento_desparasitacion')),
          findsNothing);

      await _tapGuardar(tester);

      final box = Hive.box<Map>('consultas');
      final saved =
          Map<String, dynamic>.from(box.get('consulta-cambia-tipo') as Map);
      expect(saved['tipoEvento'], 'vacunacion');
      expect(saved['fechaVencimientoDesparasitacion'], isNull);
    });
  });

  group('ConsultaFormPage storage warning', () {
    testWidgets('should show warning banner when storage between 35-40MB',
        (tester) async {
      final result = StorageCheckResult(
        level: StorageWarningLevel.info,
        currentSizeBytes: 36 * 1024 * 1024,
        projectedSizeBytes: 36 * 1024 * 1024,
        availableBytes: 4 * 1024 * 1024,
        message: 'Almacenamiento: 36.0 MB / 40 MB usado.',
      );
      await tester.pumpWidget(_buildPageWithStorage(result));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('storage_warning_banner')), findsOneWidget);
    });

    testWidgets('should block VeteFilePicker button when storage exceeds 40MB',
        (tester) async {
      final result = StorageCheckResult(
        level: StorageWarningLevel.error,
        currentSizeBytes: 41 * 1024 * 1024,
        projectedSizeBytes: 41 * 1024 * 1024,
        availableBytes: 0,
        message: 'Almacenamiento lleno (41.0 MB / 40 MB).',
      );
      await tester.pumpWidget(_buildPageWithStorage(result));
      await tester.pumpAndSettle();

      final filePicker =
          tester.widget<VeteFilePicker>(find.byType(VeteFilePicker));
      expect(filePicker.enabled, isFalse);
    });

    testWidgets(
        'should show error banner with clear message when storage exceeds 40MB',
        (tester) async {
      final result = StorageCheckResult(
        level: StorageWarningLevel.error,
        currentSizeBytes: 41 * 1024 * 1024,
        projectedSizeBytes: 41 * 1024 * 1024,
        availableBytes: 0,
        message: 'Almacenamiento lleno (41.0 MB / 40 MB).',
      );
      await tester.pumpWidget(_buildPageWithStorage(result));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('storage_error_banner')), findsOneWidget);
      expect(
          find.text('Almacenamiento lleno (41.0 MB / 40 MB).'), findsOneWidget);
    });
  });
}
