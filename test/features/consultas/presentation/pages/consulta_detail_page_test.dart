import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/services/storage_monitor.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_detail_page.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_form_page.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

const _validPdfUrl = 'https://example.com/adjunto.pdf';

class _FakeStorageMonitor extends StorageMonitor {
  _FakeStorageMonitor() : super(readCurrentSize: () async => 0);

  @override
  Future<StorageCheckResult> canAddFiles(List<AttachmentFile> newFiles) async =>
      const StorageCheckResult(
        level: StorageWarningLevel.none,
        currentSizeBytes: 0,
        projectedSizeBytes: 0,
        availableBytes: 40 * 1024 * 1024,
        message: '',
      );
}

Consulta _makeConsulta({
  String id = 'consulta-1',
  String mascotaId = 'mascota-1',
  ConsultaEstado estado = ConsultaEstado.pendiente,
  String? sintomas,
  String? diagnostico,
  String? tratamiento,
  String? observaciones = 'Sin novedad',
  DateTime? proximaCita,
  List<String> adjuntos = const [],
}) {
  return Consulta(
    id: id,
    mascotaId: mascotaId,
    fechaConsulta: DateTime(2026, 8, 6),
    motivo: 'Vacunación anual',
    sintomas: sintomas,
    diagnostico: diagnostico,
    tratamiento: tratamiento,
    observaciones: observaciones,
    veterinario: 'Dr. López',
    proximaCita: proximaCita,
    adjuntos: adjuntos,
    estado: estado,
    activa: true,
    fechaAlta: DateTime(2026, 8, 6),
  );
}

Widget _buildPage(Consulta consulta, {String consultaId = 'consulta-1'}) {
  return ProviderScope(
    overrides: [
      consultaDetailProvider(consultaId).overrideWith((ref) async => consulta),
      usuarioActualProvider.overrideWithValue(
        Usuario(
          id: 'vet-1',
          nombre: 'Dr. Test',
          email: 'vet@test.com',
          rol: RolUsuario.veterinario,
          activo: true,
          fechaAlta: DateTime(2026, 1, 1),
        ),
      ),
      usuariosListProvider(null).overrideWith(
        (ref) async => [
          Usuario(
            id: 'vet-1',
            nombre: 'Dr. Test',
            email: 'vet@test.com',
            rol: RolUsuario.veterinario,
            activo: true,
            fechaAlta: DateTime(2026, 1, 1),
          ),
        ],
      ),
      storageMonitorProvider.overrideWithValue(_FakeStorageMonitor()),
    ],
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      home: ConsultaDetailPage(consultaId: consultaId),
    ),
  );
}

void main() {
  group('ConsultaDetailPage', () {
    testWidgets('should render all fields with consulta completa',
        (tester) async {
      final consulta = _makeConsulta(
        sintomas: 'Decaimiento',
        diagnostico: 'Gripe canina',
        tratamiento: 'Antibióticos por 7 días',
        proximaCita: DateTime(2026, 9, 1),
      );

      await tester.pumpWidget(_buildPage(consulta));
      await tester.pumpAndSettle();

      expect(find.text('Vacunación anual'), findsOneWidget);
      expect(find.text('Dr. López'), findsOneWidget);
      expect(find.text('Decaimiento'), findsOneWidget);
      expect(find.text('Gripe canina'), findsOneWidget);
      expect(find.text('Antibióticos por 7 días'), findsOneWidget);
      expect(find.text('Sin novedad'), findsOneWidget);
    });

    testWidgets(
        'should show placeholder - for null optional fields (sintomas, diagnostico, tratamiento, proximaCita)',
        (tester) async {
      final consulta = _makeConsulta();

      await tester.pumpWidget(_buildPage(consulta));
      await tester.pumpAndSettle();

      expect(find.text('-'), findsNWidgets(4));
    });

    testWidgets('should show estado chip with correct color', (tester) async {
      final consulta = _makeConsulta(estado: ConsultaEstado.finalizada);

      await tester.pumpWidget(_buildPage(consulta));
      await tester.pumpAndSettle();

      expect(find.text('Finalizada'), findsOneWidget);

      final chip = tester.widget<Chip>(find.byKey(const Key('estado_chip')));
      final colors =
          Theme.of(tester.element(find.byKey(const Key('estado_chip'))))
              .extension<VeteColors>()!;
      expect(chip.backgroundColor, colors.success);
    });

    testWidgets('should navigate to ConsultaFormPage when tap Edit button',
        (tester) async {
      final consulta = _makeConsulta();

      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildPage(consulta));
      await tester.pumpAndSettle();

      final btn = find.byKey(const Key('btn_editar'));
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();
      await tester.tap(btn);
      await tester.pumpAndSettle();

      expect(find.byType(ConsultaFormPage), findsOneWidget);
    });

    testWidgets('should show corrupt_file_indicator for malformed adjunto URL',
        (tester) async {
      final consulta = _makeConsulta(
        adjuntos: const ['', _validPdfUrl],
      );

      await tester.pumpWidget(_buildPage(consulta));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('corrupt_file_indicator')), findsOneWidget);
    });
  });
}
