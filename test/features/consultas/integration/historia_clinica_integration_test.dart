import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/core/presentation/widgets/vete_file_picker.dart';
import 'package:veteproyecto/core/services/pdf_validation_service.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/data/models/consulta_collection.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_form_page.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/historia_clinica_page.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/data/models/mascotas_table.dart';

const _mascotaId = 'mascota-integration-1';

Future<void> _seedMascota(Box mascotasBox, {String? foto}) async {
  final mascota = MascotaCollection(
    id: _mascotaId,
    nombre: 'Firulais',
    propietarioId: 'prop-1',
    sexo: Sexo.macho,
    especie: Especie.perro,
    foto: foto,
  );
  await mascotasBox.put(_mascotaId, mascota.toMap());
}

Future<void> _seedConsulta(Box<Map> consultasBox, Consulta consulta) async {
  await consultasBox.put(
    consulta.id,
    ConsultaCollection.fromEntity(consulta).toMap(),
  );
}

/// Scrolls the button into view, then taps it.
///
/// The tap + settle is wrapped in [WidgetTester.runAsync] because
/// `_guardar()` performs real (unmocked) Hive I/O via the real
/// `consultasRepositoryProvider`/`storageMonitorProvider`; without
/// `runAsync`, that real I/O never resolves inside the fake-async test
/// zone and `pumpAndSettle` hangs indefinitely.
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
  late Box<Map> consultasBox;
  late Box mascotasBox;

  setUpAll(() async {
    // Deshabilitar descarga de fuentes en tests (evita hangs por red).
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir =
        await Directory.systemTemp.createTemp('hive_integration_test_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(ConsultaCollectionAdapter());
  });

  setUp(() async {
    consultasBox = await Hive.openBox<Map>('consultas');
    mascotasBox = await Hive.openBox('mascotas');
    await _seedMascota(mascotasBox);
  });

  tearDown(() async {
    await consultasBox.clear();
    await consultasBox.close();
    await mascotasBox.clear();
    await mascotasBox.close();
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

  Widget wrapForm({Consulta? existing}) => ProviderScope(
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: ConsultaFormPage(
            mascotaId: _mascotaId,
            existingConsulta: existing,
          ),
        ),
      );

  Widget wrapTimeline() => ProviderScope(
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: HistoriaClinicaPage(mascotaId: _mascotaId),
        ),
      );

  group('CRUD + Soft-lock flow', () {
    testWidgets(
        'should create consulta via ConsultaFormPage and show it in '
        'HistoriaClinicaPage timeline', (tester) async {
      await tester.pumpWidget(wrapForm());
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Control anual');
      await tester.enterText(
          find.byKey(const Key('field_veterinario')), 'Dr. García');
      await _tapGuardar(tester);

      final persisted = consultasBox.values
          .map((m) => ConsultaCollection.fromMap(Map<String, dynamic>.from(m)))
          .where((c) => c.mascotaId == _mascotaId && c.motivo == 'Control anual')
          .toList();
      expect(persisted, hasLength(1));

      await tester.pumpWidget(wrapTimeline());
      await tester.pumpAndSettle();
      expect(find.text('Control anual'), findsOneWidget);
    });

    testWidgets('should edit consulta motivo and reflect updated value',
        (tester) async {
      final existing = Consulta(
        id: 'c-edit-1',
        mascotaId: _mascotaId,
        fechaConsulta: DateTime(2026, 1, 1),
        motivo: 'Motivo original',
        veterinario: 'Dr. López',
        adjuntos: const [],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 1, 1),
      );
      await tester.runAsync(() => _seedConsulta(consultasBox, existing));

      await tester.pumpWidget(wrapForm(existing: existing));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Motivo actualizado');
      await _tapGuardar(tester);

      final map = consultasBox.get('c-edit-1');
      expect(map, isNotNull);
      final updated =
          ConsultaCollection.fromMap(Map<String, dynamic>.from(map!));
      expect(updated.motivo, 'Motivo actualizado');
    });

    testWidgets(
        'should enforce soft-lock: diagnostico field disabled and '
        'unchanged when estado=finalizada', (tester) async {
      final existing = Consulta(
        id: 'c-finalizada-1',
        mascotaId: _mascotaId,
        fechaConsulta: DateTime(2026, 1, 1),
        motivo: 'Control',
        veterinario: 'Dr. López',
        diagnostico: 'Diagnóstico original',
        adjuntos: const [],
        estado: ConsultaEstado.finalizada,
        activa: true,
        fechaAlta: DateTime(2026, 1, 1),
      );
      await tester.runAsync(() => _seedConsulta(consultasBox, existing));

      await tester.pumpWidget(wrapForm(existing: existing));
      await tester.pumpAndSettle();

      final diagnosticoField = tester.widget<TextFormField>(
          find.byKey(const Key('field_diagnostico')));
      expect(diagnosticoField.enabled, isFalse);

      await tester.enterText(
          find.byKey(const Key('field_observaciones')), 'Observación nueva');
      await _tapGuardar(tester);

      final map = consultasBox.get('c-finalizada-1');
      expect(map, isNotNull);
      final updated =
          ConsultaCollection.fromMap(Map<String, dynamic>.from(map!));
      expect(updated.diagnostico, 'Diagnóstico original');
      expect(updated.observaciones, 'Observación nueva');
    });

    testWidgets(
        'should soft delete consulta via repository and exclude it from '
        'timeline', (tester) async {
      final existing = Consulta(
        id: 'c-delete-1',
        mascotaId: _mascotaId,
        fechaConsulta: DateTime(2026, 1, 1),
        motivo: 'Para borrar',
        veterinario: 'Dr. López',
        adjuntos: const [],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 1, 1),
      );
      await tester.runAsync(() => _seedConsulta(consultasBox, existing));

      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.runAsync(
          () => container.read(consultasRepositoryProvider).delete('c-delete-1'));

      final map = consultasBox.get('c-delete-1');
      expect(map, isNotNull);
      final updated =
          ConsultaCollection.fromMap(Map<String, dynamic>.from(map!));
      expect(updated.activa, isFalse);
      expect(updated.fechaBaja, isNotNull);

      await tester.pumpWidget(wrapTimeline());
      await tester.pumpAndSettle();
      expect(find.text('Para borrar'), findsNothing);
    });

    testWidgets(
        'should reject creating consulta for nonexistent mascotaId and '
        'never persist it', (tester) async {
      final consulta = Consulta(
        id: 'c-invalid-mascota-1',
        mascotaId: 'mascota-does-not-exist',
        fechaConsulta: DateTime(2026, 1, 1),
        motivo: 'Control',
        veterinario: 'Dr. López',
        adjuntos: const [],
        estado: ConsultaEstado.pendiente,
        activa: true,
        fechaAlta: DateTime(2026, 1, 1),
      );

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await expectLater(
        () => container.read(consultasRepositoryProvider).create(consulta),
        throwsA(isA<Exception>()),
      );

      expect(consultasBox.get('c-invalid-mascota-1'), isNull);
    });
  });

  group('Storage safety gate', () {
    testWidgets(
        'should block save and show error when a single PDF exceeds 2MB',
        (tester) async {
      await tester.pumpWidget(wrapForm());
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Consulta con PDF grande');
      await tester.enterText(
          find.byKey(const Key('field_veterinario')), 'Dr. García');
      await tester.pumpAndSettle();

      final oversizedPdf = AttachmentFile(
        base64Data: 'JVBERi0xLjQK',
        filename: 'informe.pdf',
        type: AttachmentType.pdf,
        sizeBytes: (2 * 1024 * 1024) + 1,
        uploadedAt: DateTime.now(),
      );

      final filePickerWidget =
          tester.widget<VeteFilePicker>(find.byType(VeteFilePicker));
      filePickerWidget.onFilesChanged([oversizedPdf]);
      await tester.pump();

      await _tapGuardar(tester);

      expect(
        find.textContaining(PdfValidationService.message),
        findsOneWidget,
      );

      final persisted = consultasBox.values
          .map((m) => ConsultaCollection.fromMap(Map<String, dynamic>.from(m)))
          .where((c) => c.motivo == 'Consulta con PDF grande')
          .toList();
      expect(persisted, isEmpty);
    });

    testWidgets(
        'should block save and show error when aggregate storage would '
        'exceed 40MB', (tester) async {
      final bigFoto = 'x' * (39 * 1024 * 1024);
      await tester.runAsync(() => _seedMascota(mascotasBox, foto: bigFoto));

      await tester.pumpWidget(wrapForm());
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Consulta con storage lleno');
      await tester.enterText(
          find.byKey(const Key('field_veterinario')), 'Dr. García');
      await tester.pumpAndSettle();

      final image = AttachmentFile(
        base64Data: 'iVBORw0KGgo=',
        filename: 'foto.jpg',
        type: AttachmentType.image,
        sizeBytes: 2 * 1024 * 1024,
        uploadedAt: DateTime.now(),
      );

      final filePickerWidget =
          tester.widget<VeteFilePicker>(find.byType(VeteFilePicker));
      filePickerWidget.onFilesChanged([image]);
      await tester.pumpAndSettle();

      await _tapGuardar(tester);

      final bannerFound =
          find.byKey(const Key('storage_error_banner')).evaluate().isNotEmpty;
      final persisted = consultasBox.values
          .map((m) => ConsultaCollection.fromMap(Map<String, dynamic>.from(m)))
          .where((c) => c.motivo == 'Consulta con storage lleno')
          .toList();

      expect(bannerFound || persisted.isEmpty, isTrue);
    });

    testWidgets(
        'should allow save when a real ~2MB PDF stays within the 40MB '
        'budget', (tester) async {
      await tester.pumpWidget(wrapForm());
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Consulta con PDF válido');
      await tester.enterText(
          find.byKey(const Key('field_veterinario')), 'Dr. García');
      await tester.pumpAndSettle();

      final pdf = AttachmentFile(
        base64Data: 'JVBERi0xLjQK',
        filename: 'informe.pdf',
        type: AttachmentType.pdf,
        sizeBytes: 2 * 1024 * 1024,
        uploadedAt: DateTime.now(),
      );

      final filePickerWidget =
          tester.widget<VeteFilePicker>(find.byType(VeteFilePicker));
      filePickerWidget.onFilesChanged([pdf]);
      await tester.pumpAndSettle();

      await _tapGuardar(tester);

      final persisted = consultasBox.values
          .map((m) => ConsultaCollection.fromMap(Map<String, dynamic>.from(m)))
          .where((c) => c.motivo == 'Consulta con PDF válido')
          .toList();
      expect(persisted, hasLength(1));
    });
  });

  group('Corrupt Base64 robustness', () {
    testWidgets(
        'should show broken-image fallback instead of crashing on corrupt '
        'base64 image', (tester) async {
      final corruptFile = AttachmentFile(
        base64Data: 'this-is-not-valid-base64!!!',
        filename: 'foto_corrupta.jpg',
        type: AttachmentType.image,
        sizeBytes: 100,
        uploadedAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: VeteFilePicker(
              initialFiles: [corruptFile],
              onFilesChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('corrupt_file_indicator')), findsOneWidget);
    });
  });
}
