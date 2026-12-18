import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:veteproyecto/core/presentation/widgets/vete_file_picker.dart';
import 'package:veteproyecto/core/providers/storage_provider.dart';
import 'package:veteproyecto/core/services/pdf_validation_service.dart';
import 'package:veteproyecto/core/services/storage_monitor.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_form_page.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/historia_clinica_page.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

import '../../../helpers/storage_test_helpers.dart';
import '../../../helpers/supabase_test_helpers.dart';

const _mascotaId = 'mascota-integration-1';

final _vetUsuario = Usuario(
  id: 'vet-integration-1',
  nombre: 'Dr. García',
  email: 'vet-integration@test.com',
  rol: RolUsuario.veterinario,
  activo: true,
  fechaAlta: DateTime(2026, 1, 1),
);

/// Siembra una fila de 'historias_clinicas' en el backend simulado (ver
/// [FakePostgrestBackend]) con el mismo formato (snake_case) que produce el
/// repositorio real, para poder editarla/eliminarla en los tests.
void _seedConsultaRow(FakePostgrestBackend backend, Consulta consulta) {
  backend.rows.add({
    'id': consulta.id,
    'mascota_id': consulta.mascotaId,
    'motivo_consulta': consulta.motivo,
    'diagnostico': consulta.diagnostico,
    'tratamiento': consulta.tratamiento,
    'observaciones': consulta.observaciones,
    'veterinario_id': consulta.veterinario,
    'estado': consulta.estado.name,
    'activa': consulta.activa,
    'fecha_alta': consulta.fechaAlta.toIso8601String(),
    'adjuntos': consulta.adjuntos,
    'fecha_atencion': consulta.fechaConsulta.toIso8601String(),
    'sintomas': consulta.sintomas,
    'proxima_cita': consulta.proximaCita?.toIso8601String(),
    'tipo_evento': consulta.tipoEvento.name,
  });
}

/// Scrolls the button into view, then taps it.
///
/// El tap + settle se envuelve en [WidgetTester.runAsync] porque `_guardar()`
/// dispara llamadas HTTP (simuladas por [FakePostgrestBackend], sin red
/// real) a través del `consultasRepositoryProvider`/`storageMonitorProvider`
/// reales; sin `runAsync` esas operaciones async no se resuelven dentro de
/// la fake-async test zone y `pumpAndSettle` queda colgado.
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

Future<void> _selectVeterinario(WidgetTester tester, String nombre) async {
  final field = find.byKey(const Key('field_veterinario'));
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(nombre).last);
  await tester.pumpAndSettle();
}

void main() {
  late FakePostgrestBackend backend;

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    backend = FakePostgrestBackend('historias_clinicas');
    backend.rowsFor('mascotas').add({'id': _mascotaId});
  });

  Widget wrapForm({
    Consulta? existing,
    StorageMonitor? storageMonitor,
  }) =>
      ProviderScope(
        overrides: [
          supabaseClientProvider.overrideWithValue(backend.client),
          supabaseStorageServiceProvider.overrideWithValue(
            FakeStorageService(backend.client),
          ),
          usuarioActualProvider.overrideWithValue(_vetUsuario),
          usuariosListProvider(null).overrideWith((ref) async => [_vetUsuario]),
          if (storageMonitor != null)
            storageMonitorProvider.overrideWithValue(storageMonitor),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: ConsultaFormPage(
            mascotaId: _mascotaId,
            existingConsulta: existing,
          ),
        ),
      );

  Widget wrapTimeline() => ProviderScope(
        overrides: [
          supabaseClientProvider.overrideWithValue(backend.client),
        ],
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
      await _selectVeterinario(tester, 'Dr. García');
      await _tapGuardar(tester);
      await tester.pump();
      await tester.pumpAndSettle();

      final persisted = backend.rows
          .where((r) =>
              r['mascota_id'] == _mascotaId &&
              r['motivo_consulta'] == 'Control anual')
          .toList();
      expect(persisted, hasLength(1));

      // Fuerza un desmontaje completo antes de montar HistoriaClinicaPage:
      // reusar el elemento del Navigator de wrapForm() (cuyo único route ya
      // se hizo pop() en _guardar()) dispara un assert interno de Flutter
      // ('_history.isNotEmpty') si se reconstruye en vez de recrearse.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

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
      _seedConsultaRow(backend, existing);

      await tester.pumpWidget(wrapForm(existing: existing));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Motivo actualizado');
      await _tapGuardar(tester);

      final updated = backend.rows.firstWhere((r) => r['id'] == 'c-edit-1');
      expect(updated['motivo_consulta'], 'Motivo actualizado');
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
      _seedConsultaRow(backend, existing);

      await tester.pumpWidget(wrapForm(existing: existing));
      await tester.pumpAndSettle();

      final diagnosticoField = tester.widget<TextFormField>(
          find.byKey(const Key('field_diagnostico')));
      expect(diagnosticoField.enabled, isFalse);

      await tester.enterText(
          find.byKey(const Key('field_observaciones')), 'Observación nueva');
      await _tapGuardar(tester);

      final updated =
          backend.rows.firstWhere((r) => r['id'] == 'c-finalizada-1');
      expect(updated['diagnostico'], 'Diagnóstico original');
      expect(updated['observaciones'], 'Observación nueva');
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
      _seedConsultaRow(backend, existing);

      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(backend.client)],
      );
      addTearDown(container.dispose);
      await tester.runAsync(
          () => container.read(consultasRepositoryProvider).delete('c-delete-1'));

      final updated = backend.rows.firstWhere((r) => r['id'] == 'c-delete-1');
      expect(updated['activa'], isFalse);
      expect(updated['fecha_baja'], isNotNull);

      await tester.pumpWidget(wrapTimeline());
      await tester.pumpAndSettle();
      expect(find.text('Para borrar'), findsNothing);
    });

    testWidgets(
        'should reject creating consulta for nonexistent mascotaId and '
        'never persist it', (tester) async {
      // La validación de existencia se hace contra Hive (mascotasRepository),
      // y este ID no fue sembrado en el box de mascotas.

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

      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(backend.client)],
      );
      addTearDown(container.dispose);

      await expectLater(
        () => container.read(consultasRepositoryProvider).create(consulta),
        throwsA(isA<Exception>()),
      );

      expect(backend.rows.where((r) => r['id'] == 'c-invalid-mascota-1'),
          isEmpty);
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
      await _selectVeterinario(tester, 'Dr. García');
      await tester.pumpAndSettle();

      final oversizedPdf = AttachmentFile(
        bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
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

      final persisted = backend.rows
          .where((r) => r['motivo_consulta'] == 'Consulta con PDF grande')
          .toList();
      expect(persisted, isEmpty);
    });

    testWidgets(
        'should not show storage warnings or block save with a near-full '
        '40MB budget', (tester) async {
      await tester.pumpWidget(wrapForm(
        storageMonitor: StorageMonitor(
          readCurrentSize: () async => 39 * 1024 * 1024,
        ),
      ));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Consulta con storage lleno');
      await _selectVeterinario(tester, 'Dr. García');
      await tester.pumpAndSettle();

      final image = AttachmentFile(
        bytes: Uint8List.fromList([0x89, 0x50, 0x4e, 0x47]),
        filename: 'foto.jpg',
        type: AttachmentType.image,
        sizeBytes: 2 * 1024 * 1024,
        uploadedAt: DateTime.now(),
      );

      final filePickerWidget =
          tester.widget<VeteFilePicker>(find.byType(VeteFilePicker));
      filePickerWidget.onFilesChanged([image]);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('storage_error_banner')), findsNothing);
      expect(find.byKey(const Key('storage_warning_banner')), findsNothing);

      await _tapGuardar(tester);

      final persisted = backend.rows
          .where((r) => r['motivo_consulta'] == 'Consulta con storage lleno')
          .toList();

      expect(persisted, hasLength(1));
    });

    testWidgets(
        'should allow save when a real ~2MB PDF stays within the 40MB '
        'budget', (tester) async {
      await tester.pumpWidget(wrapForm());
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('field_motivo')), 'Consulta con PDF válido');
      await _selectVeterinario(tester, 'Dr. García');
      await tester.pumpAndSettle();

      final pdf = AttachmentFile(
        bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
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

      final persisted = backend.rows
          .where((r) => r['motivo_consulta'] == 'Consulta con PDF válido')
          .toList();
      expect(persisted, hasLength(1));
    });
  });

  group('Corrupt attachment robustness', () {
    testWidgets(
        'should show broken-image fallback instead of crashing on corrupt '
        'attachment', (tester) async {
      final corruptFile = AttachmentFile(
        url: '',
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
