import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/services/storage_monitor.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_detail_page.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_form_page.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/historia_clinica_page.dart';
import 'package:veteproyecto/features/consultas/presentation/services/historia_clinica_pdf_service.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

class _FakeStorageMonitor extends StorageMonitor {
  _FakeStorageMonitor() : super(readCurrentSize: () async => 0);

  @override
  Future<StorageCheckResult> canAddFiles(List<AttachmentFile> newFiles) async =>
      const StorageCheckResult(
        level: StorageWarningLevel.none,
        currentSizeBytes: 0,
        projectedSizeBytes: 0,
        availableBytes: StorageMonitor.maxTotalSize,
        message: '',
      );
}

class _FakePdfService extends HistoriaClinicaPdfService {
  _FakePdfService({this.fail = false});

  final bool fail;
  int buildCalls = 0;
  List<Consulta>? lastEventos;

  @override
  Future<Uint8List> buildPdf({
    required Mascota mascota,
    Propietario? propietario,
    required List<Consulta> eventos,
    Map<String, String> nombresVeterinarios = const {},
    bool compress = true,
  }) async {
    buildCalls++;
    lastEventos = eventos;
    if (fail) throw Exception('falla simulada');
    return Uint8List.fromList(const [1, 2, 3]);
  }

  @override
  Future<void> shareOrPrint(
    Uint8List bytes, {
    required String fileName,
  }) async {}
}

Mascota _makeMascota() => Mascota(
      id: 'mascota-1',
      nombre: 'Firuláis',
      especie: Especie.perro,
      sexo: Sexo.macho,
      propietarioId: 'prop-1',
      fechaAlta: DateTime(2024, 1, 1),
    );

Propietario _makePropietario() => Propietario(
      id: 'prop-1',
      nombre: 'Ana',
      apellido: 'Gómez',
      telefono: '1155555555',
      fechaAlta: DateTime(2024, 1, 1),
    );

List<Override> _permisosOverrides({bool crear = true, bool exportar = true}) => [
      puedeProvider.overrideWith((ref, permiso) {
        if (permiso == Permiso.historiaClinicaCrear) return crear;
        if (permiso == Permiso.historiaClinicaExportar) return exportar;
        return false;
      }),
    ];

List<Override> _exportOverrides(_FakePdfService service) => [
      historiaClinicaPdfServiceProvider.overrideWithValue(service),
      mascotaByIdProvider('mascota-1').overrideWith(
        (ref) async => _makeMascota(),
      ),
      getPropietarioByIdProvider('prop-1').overrideWith(
        (ref) async => _makePropietario(),
      ),
      ..._permisosOverrides(exportar: true),
    ];


Consulta _makeConsulta({
  String id = 'test-1',
  String mascotaId = 'mascota-1',
  ConsultaEstado estado = ConsultaEstado.pendiente,
  required DateTime fecha,
  String motivo = 'Vacuna anual',
  String veterinario = 'Dr. Smith',
  TipoEvento tipoEvento = TipoEvento.consultaGeneral,
}) {
  return Consulta(
    id: id,
    mascotaId: mascotaId,
    fechaConsulta: fecha,
    motivo: motivo,
    veterinario: veterinario,
    adjuntos: const [],
    estado: estado,
    activa: true,
    fechaAlta: fecha,
    tipoEvento: tipoEvento,
  );
}

void main() {
  group('HistoriaClinicaPage', () {
    testWidgets(
      'should show empty state when no consultas exist',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._permisosOverrides(),
              consultasByMascotaProvider('mascota-1').overrideWith(
                (ref) async => [],
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const HistoriaClinicaPage(mascotaId: 'mascota-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('No hay consultas'), findsOneWidget);
      },
    );

    testWidgets(
      'should show ListView with 3 consultas in DESC order',
      (tester) async {
        final consultas = [
          _makeConsulta(
            id: '1',
            fecha: DateTime(2026, 6, 4),
            motivo: 'Consulta junio',
          ),
          _makeConsulta(
            id: '2',
            fecha: DateTime(2026, 8, 6),
            motivo: 'Consulta agosto',
          ),
          _makeConsulta(
            id: '3',
            fecha: DateTime(2026, 7, 5),
            motivo: 'Consulta julio',
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._permisosOverrides(),
              consultasByMascotaProvider('mascota-1').overrideWith(
                (ref) async => consultas,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const HistoriaClinicaPage(mascotaId: 'mascota-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Consulta agosto'), findsOneWidget);
        expect(find.text('Consulta julio'), findsOneWidget);
        expect(find.text('Consulta junio'), findsOneWidget);

        // Verify DESC order: agosto > julio > junio
        final agostoOffset =
            tester.getTopLeft(find.text('Consulta agosto')).dy;
        final julioOffset = tester.getTopLeft(find.text('Consulta julio')).dy;
        final junioOffset = tester.getTopLeft(find.text('Consulta junio')).dy;
        expect(agostoOffset, lessThan(julioOffset));
        expect(julioOffset, lessThan(junioOffset));
      },
    );

    testWidgets(
      'should navigate to ConsultaFormPage with correct mascotaId when tap FAB',
      (tester) async {
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) =>
                  const HistoriaClinicaPage(mascotaId: 'mascota-1'),
            ),
            GoRoute(
              path: '/consultas/nueva',
              builder: (context, state) {
                final mascotaId = state.extra as String;
                return ConsultaFormPage(mascotaId: mascotaId);
              },
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._permisosOverrides(),
              consultasByMascotaProvider('mascota-1').overrideWith(
                (ref) async => [],
              ),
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
            child: MaterialApp.router(
              theme: AppTheme.darkTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('fab_nueva_consulta')));
        await tester.pumpAndSettle();

        expect(find.byType(ConsultaFormPage), findsOneWidget);
        final formPage = tester.widget<ConsultaFormPage>(
          find.byType(ConsultaFormPage),
        );
        expect(formPage.mascotaId, 'mascota-1');

        // Campos editables: el motivo (requerido) debe aceptar texto.
        await tester.enterText(
          find.byKey(const Key('field_motivo')),
          'Chequeo general',
        );
        await tester.pump();
        expect(find.text('Chequeo general'), findsOneWidget);
      },
    );

    testWidgets(
      'should navigate to ConsultaDetailPage when tap timeline card',
      (tester) async {
        final consulta = _makeConsulta(id: '1', fecha: DateTime(2026, 8, 6));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._permisosOverrides(),
              consultasByMascotaProvider('mascota-1').overrideWith(
                (ref) async => [consulta],
              ),
              consultaDetailProvider('1').overrideWith(
                (ref) async => consulta,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const HistoriaClinicaPage(mascotaId: 'mascota-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(consulta.motivo));
        await tester.pumpAndSettle();

        expect(find.byType(ConsultaDetailPage), findsOneWidget);
      },
    );

    testWidgets(
      'should paginate timeline and show visible range (REQ-023)',
      (tester) async {
        final consultas = List.generate(
          45,
          (i) => _makeConsulta(
            id: '$i',
            fecha: DateTime(2024, 1, 1).add(Duration(days: i)),
            motivo: 'Evento $i',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._permisosOverrides(),
              consultasByMascotaProvider('mascota-1').overrideWith(
                (ref) async => consultas,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const HistoriaClinicaPage(mascotaId: 'mascota-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Página 1: rango visible y el más reciente arriba.
        expect(find.textContaining('1-20 de 45'), findsOneWidget);
        expect(find.text('Evento 44'), findsOneWidget);
        expect(find.text('Evento 24'), findsNothing);

        await tester.tap(find.byKey(const Key('btn_pagina_siguiente')));
        await tester.pumpAndSettle();

        // Página 2: subconjunto y rango visible actualizados.
        expect(find.textContaining('21-40 de 45'), findsOneWidget);
        expect(find.text('Evento 24'), findsOneWidget);
        expect(find.text('Evento 44'), findsNothing);

        await tester.tap(find.byKey(const Key('btn_pagina_anterior')));
        await tester.pumpAndSettle();

        expect(find.textContaining('1-20 de 45'), findsOneWidget);
        expect(find.text('Evento 44'), findsOneWidget);
      },
    );

    testWidgets(
      'should combine tipo + veterinario filters (REQ-024)',
      (tester) async {
        final consultas = [
          _makeConsulta(
            id: 'a',
            fecha: DateTime(2024, 5, 10),
            motivo: 'Consulta Martínez',
            veterinario: 'Dra. Martínez',
            tipoEvento: TipoEvento.vacunacion,
          ),
          _makeConsulta(
            id: 'b',
            fecha: DateTime(2024, 5, 11),
            motivo: 'Consulta García',
            veterinario: 'Dr. García',
            tipoEvento: TipoEvento.vacunacion,
          ),
          _makeConsulta(
            id: 'c',
            fecha: DateTime(2024, 5, 12),
            motivo: 'Cirugía Martínez',
            veterinario: 'Dra. Martínez',
            tipoEvento: TipoEvento.cirugia,
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._permisosOverrides(),
              consultasByMascotaProvider('mascota-1').overrideWith(
                (ref) async => consultas,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const HistoriaClinicaPage(mascotaId: 'mascota-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Filtrar por tipo: solo vacunaciones.
        await tester.tap(find.byKey(const Key('filtro_tipo_evento')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Vacunación').last);
        await tester.pumpAndSettle();

        expect(find.text('Consulta Martínez'), findsOneWidget);
        expect(find.text('Consulta García'), findsOneWidget);
        expect(find.text('Cirugía Martínez'), findsNothing);

        // Combinar con veterinario parcial case-insensitive.
        await tester.enterText(
          find.byKey(const Key('filtro_veterinario')),
          'GARC',
        );
        await tester.pumpAndSettle();

        expect(find.text('Consulta García'), findsOneWidget);
        expect(find.text('Consulta Martínez'), findsNothing);
        expect(find.text('Cirugía Martínez'), findsNothing);
      },
    );

    testWidgets(
      'should show empty state with clear filters button (REQ-024)',
      (tester) async {
        final consultas = [
          _makeConsulta(id: '1', fecha: DateTime(2024, 5, 10), motivo: 'Uno'),
          _makeConsulta(id: '2', fecha: DateTime(2024, 5, 11), motivo: 'Dos'),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._permisosOverrides(),
              consultasByMascotaProvider('mascota-1').overrideWith(
                (ref) async => consultas,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const HistoriaClinicaPage(mascotaId: 'mascota-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('filtro_veterinario')),
          'zzz sin coincidencias',
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('No hay eventos'), findsOneWidget);
        expect(
          find.byKey(const Key('btn_limpiar_filtros')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('btn_limpiar_filtros')));
        await tester.pumpAndSettle();

        expect(find.text('Uno'), findsOneWidget);
        expect(find.text('Dos'), findsOneWidget);
        expect(find.textContaining('No hay eventos'), findsNothing);
      },
    );

    testWidgets(
      'should export filtered consultas (REQ-025)',
      (tester) async {
        final service = _FakePdfService();
        final consultas = [
          _makeConsulta(
            id: 'a',
            fecha: DateTime(2024, 5, 10),
            motivo: 'Consulta Martínez',
            veterinario: 'Dra. Martínez',
            tipoEvento: TipoEvento.vacunacion,
          ),
          _makeConsulta(
            id: 'b',
            fecha: DateTime(2024, 5, 11),
            motivo: 'Consulta García',
            veterinario: 'Dr. García',
            tipoEvento: TipoEvento.vacunacion,
          ),
          _makeConsulta(
            id: 'c',
            fecha: DateTime(2024, 5, 12),
            motivo: 'Cirugía Martínez',
            veterinario: 'Dra. Martínez',
            tipoEvento: TipoEvento.cirugia,
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._exportOverrides(service),
              consultasByMascotaProvider('mascota-1').overrideWith(
                (ref) async => consultas,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const Scaffold(
                body: HistoriaClinicaPage(mascotaId: 'mascota-1'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('filtro_tipo_evento')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Vacunación').last);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_exportar_pdf')));
        await tester.pumpAndSettle();

        expect(service.buildCalls, 1);
        expect(service.lastEventos, hasLength(2));
        expect(
          service.lastEventos!.every(
            (c) => c.tipoEvento == TipoEvento.vacunacion,
          ),
          isTrue,
        );
        expect(
          find.byKey(const Key('snackbar_error_export_pdf')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'should show snackbar on export error and preserve filters/page',
      (tester) async {
        final service = _FakePdfService(fail: true);
        final consultas = List.generate(
          25,
          (i) => _makeConsulta(
            id: '$i',
            fecha: DateTime(2024, 1, 1).add(Duration(days: i)),
            motivo: 'Evento $i',
            veterinario: 'Dr. Smith',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._exportOverrides(service),
              consultasByMascotaProvider('mascota-1').overrideWith(
                (ref) async => consultas,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const Scaffold(
                body: HistoriaClinicaPage(mascotaId: 'mascota-1'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_pagina_siguiente')));
        await tester.pumpAndSettle();
        expect(find.textContaining('21-25 de 25'), findsOneWidget);

        await tester.tap(find.byKey(const Key('btn_exportar_pdf')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('snackbar_error_export_pdf')),
          findsOneWidget,
        );
        expect(find.textContaining('Error al exportar el PDF'), findsOneWidget);

        // El estado de la pantalla se conserva tras la falla.
        expect(find.textContaining('21-25 de 25'), findsOneWidget);
        expect(find.text('Evento 4'), findsOneWidget);
        expect(find.text('Evento 24'), findsNothing);
      },
    );
  });
}
