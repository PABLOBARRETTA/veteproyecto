import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/delete_mascota_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/reactivate_mascota_usecase.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/mascota_detail_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

import '../../../../helpers/sesion_test_helpers.dart';

class _FakeDeleteMascotaUseCase implements DeleteMascotaUseCase {
  String? deletedId;

  @override
  Future<bool> call(String id) async {
    deletedId = id;
    return true;
  }
}

class _FakeReactivateMascotaUseCase implements ReactivateMascotaUseCase {
  String? reactivatedId;

  @override
  Future<bool> call(String id) async {
    reactivatedId = id;
    return true;
  }
}

class _ListProbe extends ConsumerWidget {
  const _ListProbe();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mascotas = ref.watch(mascotasSearchProvider(''));
    return Scaffold(
      body: Column(
        children: [
          Text('lista:${mascotas.valueOrNull?.length ?? -1}'),
          ElevatedButton(
            onPressed: () => context.push('/mascotas/mascota-1'),
            child: const Text('abrir detalle'),
          ),
        ],
      ),
    );
  }
}

final _puedeDarDeBajaTest = StateProvider<bool>((ref) => true);

final _testMascota = Mascota(
  id: 'mascota-1',
  nombre: 'Rex',
  especie: Especie.perro,
  sexo: Sexo.macho,
  propietarioId: 'prop-1',
  fechaAlta: DateTime(2025, 1, 1),
);

final _inactiveMascota = Mascota(
  id: 'mascota-1',
  nombre: 'Rex',
  especie: Especie.perro,
  sexo: Sexo.macho,
  propietarioId: 'prop-1',
  estado: false,
  fechaAlta: DateTime(2025, 1, 1),
  fechaBaja: DateTime(2025, 2, 1),
);

final _testPropietario = Propietario(
  id: 'prop-1',
  nombre: 'Juan',
  apellido: 'Pérez',
  dni: '12345678',
  telefono: '555-1234',
  email: 'juan@example.com',
  fechaAlta: DateTime(2024, 1, 1),
);

List<Override> _baseOverrides({List<Override> sesion = const []}) => [
      ...sesionOverridesAdmin(),
      ...sesion,
      mascotaByIdProvider('mascota-1').overrideWith(
        (ref) async => _testMascota,
      ),
      getPropietarioByIdProvider('prop-1').overrideWith(
        (ref) async => null,
      ),
      consultasByMascotaProvider('mascota-1').overrideWith(
        (ref) async => [],
      ),
      configuracionProvider.overrideWith(
        (ref) async => const ConfiguracionRecordatorios(),
      ),
    ];

void main() {
  group('MascotaDetailPage - Historia Clínica tab', () {
    testWidgets(
      'should show Historia Clínica tab in TabBar',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: _baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const MascotaDetailPage(mascotaId: 'mascota-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Historia Clínica'), findsOneWidget);
      },
    );

    testWidgets(
      'should show HistoriaClinicaPage content when Historia Clínica tab is tapped',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: _baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const MascotaDetailPage(mascotaId: 'mascota-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Historia Clínica'));
        await tester.pumpAndSettle();

        expect(find.textContaining('No hay consultas'), findsOneWidget);
      },
    );
  });

  group('MascotaDetailPage - Vacunación tab (REQ-045)', () {
    testWidgets(
      'should show three tabs including Vacunación',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: _baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const MascotaDetailPage(mascotaId: 'mascota-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Información'), findsOneWidget);
        expect(find.text('Historia Clínica'), findsOneWidget);
        expect(find.text('Vacunación'), findsOneWidget);
      },
    );

    testWidgets(
      'should show empty vaccination carnet when Vacunación tab is tapped',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: _baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const MascotaDetailPage(mascotaId: 'mascota-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Vacunación'));
        await tester.pumpAndSettle();

        expect(find.text('No hay vacunas registradas'), findsOneWidget);
        expect(find.text('Registrar vacuna'), findsOneWidget);
      },
    );
  });

  group('MascotaDetailPage - dar de baja', () {
    testWidgets(
      'confirma con el nombre, invalida providers y muestra mensaje de éxito',
      (tester) async {
        final fakeDelete = _FakeDeleteMascotaUseCase();
        var fetchCount = 0;
        final router = GoRouter(
          initialLocation: '/mascotas',
          routes: [
            GoRoute(
              path: '/mascotas',
              builder: (_, __) => const _ListProbe(),
            ),
            GoRoute(
              path: '/mascotas/:id',
              builder: (_, state) => MascotaDetailPage(
                mascotaId: state.pathParameters['id']!,
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...sesionOverridesAdmin(),
              mascotaByIdProvider('mascota-1')
                  .overrideWith((ref) async => _testMascota),
              getPropietarioByIdProvider('prop-1')
                  .overrideWith((ref) async => null),
              consultasByMascotaProvider('mascota-1')
                  .overrideWith((ref) async => []),
              mascotasSearchProvider('').overrideWith((ref) async {
                fetchCount++;
                return <Mascota>[_testMascota];
              }),
              deleteMascotaUseCaseProvider.overrideWith((ref) => fakeDelete),
            ],
            child: MaterialApp.router(
              theme: AppTheme.darkTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('lista:1'), findsOneWidget);

        await tester.tap(find.text('abrir detalle'));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dar de baja'));
        await tester.pumpAndSettle();

        final dialog = find.byType(AlertDialog);
        expect(dialog, findsOneWidget);
        expect(
          find.descendant(of: dialog, matching: find.textContaining('Rex')),
          findsOneWidget,
        );

        await tester.tap(find.widgetWithText(TextButton, 'Dar de baja'));
        await tester.pumpAndSettle();

        expect(fakeDelete.deletedId, 'mascota-1');
        expect(
          find.text('Mascota dada de baja correctamente'),
          findsOneWidget,
        );
        expect(fetchCount, greaterThanOrEqualTo(2));
      },
    );
  });

  group('MascotaDetailPage - REQ-018 propietario', () {
    testWidgets(
      'muestra datos del propietario y acción de perfil completo',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...sesionOverridesAdmin(),
              mascotaByIdProvider('mascota-1')
                  .overrideWith((ref) async => _testMascota),
              getPropietarioByIdProvider('prop-1')
                  .overrideWith((ref) async => _testPropietario),
              consultasByMascotaProvider('mascota-1')
                  .overrideWith((ref) async => []),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const MascotaDetailPage(mascotaId: 'mascota-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cliente'), findsOneWidget);
        expect(find.text('Juan Pérez'), findsOneWidget);
        expect(find.text('12345678'), findsOneWidget);
        expect(find.text('555-1234'), findsOneWidget);
        expect(find.text('juan@example.com'), findsOneWidget);
        expect(find.text('Ver perfil completo'), findsOneWidget);
      },
    );

    testWidgets(
      'muestra mensaje cuando no hay datos del propietario',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: _baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const MascotaDetailPage(mascotaId: 'mascota-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Información de cliente no disponible'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'navega al perfil del propietario',
      (tester) async {
        final router = GoRouter(
          initialLocation: '/mascotas/mascota-1',
          routes: [
            GoRoute(
              path: '/mascotas/:id',
              builder: (_, state) => MascotaDetailPage(
                mascotaId: state.pathParameters['id']!,
              ),
            ),
            GoRoute(
              path: '/propietarios/:id',
              builder: (_, state) => Scaffold(
                body: Text('perfil:${state.pathParameters['id']}'),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...sesionOverridesAdmin(),
              mascotaByIdProvider('mascota-1')
                  .overrideWith((ref) async => _testMascota),
              getPropietarioByIdProvider('prop-1')
                  .overrideWith((ref) async => _testPropietario),
              consultasByMascotaProvider('mascota-1')
                  .overrideWith((ref) async => []),
            ],
            child: MaterialApp.router(
              theme: AppTheme.darkTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final perfilButton = find.text('Ver perfil completo');
        await tester.ensureVisible(perfilButton);
        await tester.pumpAndSettle();
        await tester.tap(perfilButton);
        await tester.pumpAndSettle();

        expect(find.text('perfil:prop-1'), findsOneWidget);
      },
    );
  });

  group('MascotaDetailPage - REQ-009 reactivación', () {
    testWidgets(
      'muestra Reactivar para inactiva y reactiva con mensaje de éxito',
      (tester) async {
        final fakeReactivate = _FakeReactivateMascotaUseCase();
        var fetchCount = 0;
        final router = GoRouter(
          initialLocation: '/mascotas',
          routes: [
            GoRoute(
              path: '/mascotas',
              builder: (_, __) => const _ListProbe(),
            ),
            GoRoute(
              path: '/mascotas/:id',
              builder: (_, state) => MascotaDetailPage(
                mascotaId: state.pathParameters['id']!,
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...sesionOverridesAdmin(),
              mascotaByIdProvider('mascota-1')
                  .overrideWith((ref) async => _inactiveMascota),
              getPropietarioByIdProvider('prop-1')
                  .overrideWith((ref) async => null),
              consultasByMascotaProvider('mascota-1')
                  .overrideWith((ref) async => []),
              mascotasSearchProvider('').overrideWith((ref) async {
                fetchCount++;
                return <Mascota>[_inactiveMascota];
              }),
              reactivateMascotaUseCaseProvider
                  .overrideWith((ref) => fakeReactivate),
            ],
            child: MaterialApp.router(
              theme: AppTheme.darkTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('lista:1'), findsOneWidget);

        await tester.tap(find.text('abrir detalle'));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();

        expect(find.text('Reactivar'), findsOneWidget);
        expect(find.text('Dar de baja'), findsNothing);

        await tester.tap(find.text('Reactivar'));
        await tester.pumpAndSettle();

        expect(fakeReactivate.reactivatedId, 'mascota-1');
        expect(find.text('Mascota reactivada exitosamente'), findsOneWidget);
        expect(fetchCount, greaterThanOrEqualTo(2));
      },
    );
  });

  group('MascotaDetailPage - REQ-094 permisos por rol', () {
    testWidgets(
        'Recepcionista: sin acciones de edición/baja/reactivar y sin tabs clínicas',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ..._baseOverrides(sesion: sesionOverridesRecepcionista()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const MascotaDetailPage(mascotaId: 'mascota-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PopupMenuButton<String>), findsNothing);
      expect(find.byType(TabBar), findsNothing);
      expect(find.text('Datos generales'), findsOneWidget);
      expect(find.text('Historia Clínica'), findsNothing);
      expect(find.text('Vacunación'), findsNothing);
    });

    testWidgets(
        'Veterinario: ve acciones y tabs clínicas (regresión permisos clínicos)',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: _baseOverrides(sesion: sesionOverridesVeterinario()),
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const MascotaDetailPage(mascotaId: 'mascota-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PopupMenuButton<String>), findsOneWidget);
      expect(find.text('Historia Clínica'), findsOneWidget);
      expect(find.text('Vacunación'), findsOneWidget);
    });

    testWidgets(
        'Acción denegada disparada igualmente: muestra mensaje y no muta (REQ-094)',
        (tester) async {
      final fakeDelete = _FakeDeleteMascotaUseCase();
      final container = ProviderContainer(
        overrides: [
          ..._baseOverrides(sesion: sesionOverridesVeterinario()),
          deleteMascotaUseCaseProvider.overrideWith((ref) => fakeDelete),
          puedeProvider.overrideWith(
            (ref, permiso) => permiso == Permiso.mascotasDarDeBaja
                ? ref.watch(_puedeDarDeBajaTest)
                : true,
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const MascotaDetailPage(mascotaId: 'mascota-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final popup = tester.widget<PopupMenuButton<String>>(
        find.byType(PopupMenuButton<String>),
      );
      container.read(_puedeDarDeBajaTest.notifier).state = false;
      popup.onSelected!('dar_baja');
      await tester.pumpAndSettle();

      expect(find.text('No tiene permisos para esta operación'), findsOneWidget);
      expect(fakeDelete.deletedId, isNull);
      expect(find.text('Confirmar baja'), findsNothing);
    });
  });
}
