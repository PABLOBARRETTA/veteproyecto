import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/delete_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/reactivate_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/propietario_detail_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

import '../../../../helpers/sesion_test_helpers.dart';

class _FakeDeletePropietarioUseCase implements DeletePropietarioUseCase {
  String? deletedId;

  @override
  Future<bool> call(String id) async {
    deletedId = id;
    return true;
  }
}

class _FakeReactivatePropietarioUseCase
    implements ReactivatePropietarioUseCase {
  String? reactivatedId;

  @override
  Future<bool> call(String id) async {
    reactivatedId = id;
    return true;
  }
}

class _ListProbe extends ConsumerWidget {
  final String detailPath;

  const _ListProbe({this.detailPath = '/propietarios/prop-1'});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propietarios = ref.watch(propietariosListProvider);
    return Scaffold(
      body: Column(
        children: [
          Text('lista:${propietarios.valueOrNull?.length ?? -1}'),
          ElevatedButton(
            onPressed: () => context.push(detailPath),
            child: const Text('abrir detalle'),
          ),
        ],
      ),
    );
  }
}

final _activePropietario = Propietario(
  id: 'prop-1',
  nombre: 'Juan',
  apellido: 'PÃ©rez',
  dni: '12345678',
  telefono: '555-1234',
  fechaAlta: DateTime(2024, 1, 1),
);

final _inactivePropietario = _activePropietario.copyWith(
  estado: false,
  fechaBaja: DateTime(2025, 2, 1),
);

List<Override> _detailOverrides(Propietario propietario) => [
      ...sesionOverridesAdmin(),
      getPropietarioByIdProvider('prop-1')
          .overrideWith((ref) async => propietario),
      mascotasByPropietarioIdProvider('prop-1').overrideWith(
        (ref) async => [],
      ),
    ];

GoRouter _detailRouter() => GoRouter(
      initialLocation: '/propietarios',
      routes: [
        GoRoute(
          path: '/propietarios',
          builder: (_, __) => const _ListProbe(),
        ),
        GoRoute(
          path: '/propietarios/:id',
          builder: (_, state) =>
              PropietarioDetailPage(id: state.pathParameters['id']!),
          routes: [
            GoRoute(
              path: 'editar',
              builder: (_, state) => Scaffold(
                body: Center(
                  child: Text('editar:${state.pathParameters['id']}'),
                ),
              ),
            ),
          ],
        ),
      ],
    );

Widget _wrapDetail({
  required List<Override> overrides,
  GoRouter? router,
  String id = 'prop-1',
}) {
  return ProviderScope(
    overrides: overrides,
    child: router != null
        ? MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: router,
          )
        : MaterialApp(
            theme: AppTheme.darkTheme,
            home: PropietarioDetailPage(id: id),
          ),
  );
}

void main() {
  group('PropietarioDetailPage Widget Tests', () {
    testWidgets('Shows loading indicator when loading', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...sesionOverridesAdmin(),
            getPropietarioByIdProvider('1').overrideWith(
              (ref) => Future.value(null),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const PropietarioDetailPage(id: '1'),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('Shows error message when error', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...sesionOverridesAdmin(),
            getPropietarioByIdProvider('1').overrideWith(
              (ref) => Future.error('Error de prueba'),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const PropietarioDetailPage(id: '1'),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.textContaining('Error'), findsOneWidget);
    });

    testWidgets('Shows personal data with DNI and direccion', (tester) async {
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'PÃ©rez',
        dni: '12345678',
        direccion: 'Calle Falsa 123',
        telefono: '123456',
        fechaAlta: DateTime.now(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...sesionOverridesAdmin(),
            getPropietarioByIdProvider('1').overrideWith(
              (ref) => Future.value(propietario),
            ),
            mascotasByPropietarioIdProvider('1').overrideWith(
              (ref) => Future.value(const []),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const PropietarioDetailPage(id: '1'),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Detalle Cliente'), findsOneWidget);
      expect(find.text('12345678'), findsOneWidget);
      expect(find.text('Calle Falsa 123'), findsOneWidget);
    });

    testWidgets('Shows "Sin datos" when DNI is null', (tester) async {
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'PÃ©rez',
        dni: null,
        telefono: '123456',
        fechaAlta: DateTime.now(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...sesionOverridesAdmin(),
            getPropietarioByIdProvider('1').overrideWith(
              (ref) => Future.value(propietario),
            ),
            mascotasByPropietarioIdProvider('1').overrideWith(
              (ref) => Future.value(const []),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const PropietarioDetailPage(id: '1'),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Sin datos'), findsWidgets);
    });

    testWidgets('Shows empty state when no mascotas', (tester) async {
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'PÃ©rez',
        telefono: '123456',
        fechaAlta: DateTime.now(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...sesionOverridesAdmin(),
            getPropietarioByIdProvider('1').overrideWith(
              (ref) => Future.value(propietario),
            ),
            mascotasByPropietarioIdProvider('1').overrideWith(
              (ref) => Future.value(const []),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const PropietarioDetailPage(id: '1'),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Sin mascotas asociadas'), findsOneWidget);
      expect(find.byIcon(Icons.pets_outlined), findsOneWidget);
    });

    testWidgets('Shows 2 ListTiles when 2 mascotas', (tester) async {
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'PÃ©rez',
        telefono: '123456',
        fechaAlta: DateTime.now(),
      );

      final mascotas = [
        Mascota(
          id: '1',
          nombre: 'Firulais',
          especie: Especie.perro,
          raza: 'Labrador',
          sexo: Sexo.macho,
          propietarioId: '1',
          fechaAlta: DateTime.now(),
        ),
        Mascota(
          id: '2',
          nombre: 'Michi',
          especie: Especie.gato,
          raza: 'SiamÃ©s',
          sexo: Sexo.hembra,
          propietarioId: '1',
          fechaAlta: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...sesionOverridesAdmin(),
            getPropietarioByIdProvider('1').overrideWith(
              (ref) => Future.value(propietario),
            ),
            mascotasByPropietarioIdProvider('1').overrideWith(
              (ref) => Future.value(mascotas),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const PropietarioDetailPage(id: '1'),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsNWidgets(2));
      expect(find.text('Firulais'), findsOneWidget);
      expect(find.text('Michi'), findsOneWidget);
    });

    testWidgets('VeteChip shows success when estado true', (tester) async {
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'PÃ©rez',
        telefono: '123456',
        fechaAlta: DateTime.now(),
      );

      final mascotas = [
        Mascota(
          id: '1',
          nombre: 'Firulais',
          especie: Especie.perro,
          raza: 'Labrador',
          sexo: Sexo.macho,
          propietarioId: '1',
          estado: true,
          fechaAlta: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...sesionOverridesAdmin(),
            getPropietarioByIdProvider('1').overrideWith(
              (ref) => Future.value(propietario),
            ),
            mascotasByPropietarioIdProvider('1').overrideWith(
              (ref) => Future.value(mascotas),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const PropietarioDetailPage(id: '1'),
          ),
        ),
      );

      await tester.pumpAndSettle();
      final chip = tester.widget<VeteChip>(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.byType(VeteChip),
        ),
      );
      expect(chip.type, ChipType.success);
    });

    testWidgets('VeteChip shows error when estado false', (tester) async {
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'PÃ©rez',
        telefono: '123456',
        fechaAlta: DateTime.now(),
      );

      final mascotas = [
        Mascota(
          id: '1',
          nombre: 'Firulais',
          especie: Especie.perro,
          raza: 'Labrador',
          sexo: Sexo.macho,
          propietarioId: '1',
          estado: false,
          fechaAlta: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...sesionOverridesAdmin(),
            getPropietarioByIdProvider('1').overrideWith(
              (ref) => Future.value(propietario),
            ),
            mascotasByPropietarioIdProvider('1').overrideWith(
              (ref) => Future.value(mascotas),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const PropietarioDetailPage(id: '1'),
          ),
        ),
      );

      await tester.pumpAndSettle();
      final chip = tester.widget<VeteChip>(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.byType(VeteChip),
        ),
      );
      expect(chip.type, ChipType.error);
    });

    testWidgets('Tapping mascota navigates to detail', (tester) async {
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'PÃ©rez',
        telefono: '123456',
        fechaAlta: DateTime.now(),
      );

      final mascotas = [
        Mascota(
          id: 'm1',
          nombre: 'Firulais',
          especie: Especie.perro,
          raza: 'Labrador',
          sexo: Sexo.macho,
          propietarioId: '1',
          fechaAlta: DateTime.now(),
        ),
      ];

      // Create a GoRouter for navigation testing
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const PropietarioDetailPage(id: '1'),
          ),
          GoRoute(
            path: '/mascotas/:id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return Scaffold(
                body: Center(child: Text('Mascota Detail: $id')),
              );
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...sesionOverridesAdmin(),
            getPropietarioByIdProvider('1').overrideWith(
              (ref) => Future.value(propietario),
            ),
            mascotasByPropietarioIdProvider('1').overrideWith(
              (ref) => Future.value(mascotas),
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap the ListTile
      await tester.ensureVisible(find.byType(ListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();

      // Verify navigation occurred
      expect(find.text('Mascota Detail: m1'), findsOneWidget);
    });
  });

  group('PropietarioDetailPage â€” REQ-003 dar de baja', () {
    testWidgets(
      'confirma con el nombre, invalida providers y muestra mensaje de Ã©xito',
      (tester) async {
        final fakeDelete = _FakeDeletePropietarioUseCase();
        var fetchCount = 0;

        await tester.pumpWidget(
          _wrapDetail(
            overrides: [
              ..._detailOverrides(_activePropietario),
              deletePropietarioUseCaseProvider
                  .overrideWith((ref) => fakeDelete),
              propietariosListProvider.overrideWith((ref) async {
                fetchCount++;
                return <Propietario>[_activePropietario];
              }),
            ],
            router: _detailRouter(),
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
          find.descendant(
              of: dialog, matching: find.textContaining('Juan PÃ©rez')),
          findsOneWidget,
        );

        await tester.tap(find.widgetWithText(TextButton, 'Dar de baja'));
        await tester.pumpAndSettle();

        expect(fakeDelete.deletedId, 'prop-1');
        expect(
          find.text('Cliente dado de baja correctamente'),
          findsOneWidget,
        );
        expect(fetchCount, greaterThanOrEqualTo(2));
        expect(find.text('lista:1'), findsOneWidget);
      },
    );

    testWidgets('cancelar la baja deja el propietario sin cambios',
        (tester) async {
      final fakeDelete = _FakeDeletePropietarioUseCase();
      var fetchCount = 0;

      await tester.pumpWidget(
        _wrapDetail(
          overrides: [
            ..._detailOverrides(_activePropietario),
            deletePropietarioUseCaseProvider.overrideWith((ref) => fakeDelete),
            propietariosListProvider.overrideWith((ref) async {
              fetchCount++;
              return <Propietario>[_activePropietario];
            }),
          ],
          router: _detailRouter(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('abrir detalle'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dar de baja'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
      await tester.pumpAndSettle();

      expect(fakeDelete.deletedId, isNull);
      expect(fetchCount, 1);
      expect(find.textContaining('correctamente'), findsNothing);
      expect(find.text('Datos Personales'), findsOneWidget);
    });
  });

  group('PropietarioDetailPage â€” REQ-004 reactivaciÃ³n', () {
    testWidgets(
      'muestra Reactivar para inactivo y reactiva con mensaje de Ã©xito',
      (tester) async {
        final fakeReactivate = _FakeReactivatePropietarioUseCase();
        var fetchCount = 0;

        await tester.pumpWidget(
          _wrapDetail(
            overrides: [
              ..._detailOverrides(_inactivePropietario),
              reactivatePropietarioUseCaseProvider
                  .overrideWith((ref) => fakeReactivate),
              propietariosListProvider.overrideWith((ref) async {
                fetchCount++;
                return <Propietario>[_inactivePropietario];
              }),
            ],
            router: _detailRouter(),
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

        expect(fakeReactivate.reactivatedId, 'prop-1');
        expect(
          find.text('Cliente reactivado exitosamente'),
          findsOneWidget,
        );
        expect(fetchCount, greaterThanOrEqualTo(2));
      },
    );
  });

  group('PropietarioDetailPage â€” menÃº Editar', () {
    testWidgets('el menÃº navega a la ruta de ediciÃ³n', (tester) async {
      await tester.pumpWidget(
        _wrapDetail(
          overrides: _detailOverrides(_activePropietario),
          router: _detailRouter(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('abrir detalle'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();

      expect(find.text('editar:prop-1'), findsOneWidget);
    });
  });

  group('PropietarioDetailPage â€” chip de estado', () {
    testWidgets('muestra Activo para un propietario activo', (tester) async {
      await tester.pumpWidget(
        _wrapDetail(overrides: _detailOverrides(_activePropietario)),
      );
      await tester.pumpAndSettle();

      final chip = tester.widget<VeteChip>(
        find.byKey(const Key('propietario-estado-chip')),
      );
      expect(chip.label, 'Activo');
      expect(chip.type, ChipType.success);
    });

    testWidgets('muestra Inactivo para un propietario dado de baja',
        (tester) async {
      await tester.pumpWidget(
        _wrapDetail(overrides: _detailOverrides(_inactivePropietario)),
      );
      await tester.pumpAndSettle();

      final chip = tester.widget<VeteChip>(
        find.byKey(const Key('propietario-estado-chip')),
      );
      expect(chip.label, 'Inactivo');
      expect(chip.type, ChipType.error);
    });
  });

  group('PropietarioDetailPage â€” REQ-001 detalle inexistente', () {
    testWidgets('muestra el estado no encontrado y permite volver al listado',
        (tester) async {
      await tester.pumpWidget(
        _wrapDetail(
          id: 'missing',
          overrides: [
            ...sesionOverridesAdmin(),
            getPropietarioByIdProvider('missing')
                .overrideWith((ref) async => null),
            propietariosListProvider.overrideWith((ref) async => []),
          ],
          router: GoRouter(
            initialLocation: '/propietarios',
            routes: [
              GoRoute(
                path: '/propietarios',
                builder: (_, __) =>
                    const _ListProbe(detailPath: '/propietarios/missing'),
              ),
              GoRoute(
                path: '/propietarios/:id',
                builder: (_, state) =>
                    PropietarioDetailPage(id: state.pathParameters['id']!),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('abrir detalle'));
      await tester.pumpAndSettle();

      expect(find.text('Cliente no encontrado'), findsOneWidget);

      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();

      expect(find.text('lista:0'), findsOneWidget);
    });
  });

  group('PropietarioDetailPage - REQ-094 permisos por rol', () {
    testWidgets('Veterinario: puede editar pero no dar de baja cliente activo',
        (tester) async {
      await tester.pumpWidget(
        _wrapDetail(
          overrides: [
            ...sesionOverridesVeterinario(),
            getPropietarioByIdProvider('prop-1')
                .overrideWith((ref) async => _activePropietario),
            mascotasByPropietarioIdProvider('prop-1').overrideWith(
              (ref) async => [],
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();

      expect(find.text('Editar'), findsOneWidget);
      expect(find.text('Dar de baja'), findsNothing);
    });

    testWidgets(
        'Recepcionista: puede editar pero no dar de baja cliente activo',
        (tester) async {
      await tester.pumpWidget(
        _wrapDetail(
          overrides: [
            ...sesionOverridesRecepcionista(),
            getPropietarioByIdProvider('prop-1')
                .overrideWith((ref) async => _activePropietario),
            mascotasByPropietarioIdProvider('prop-1').overrideWith(
              (ref) async => [],
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();

      expect(find.text('Editar'), findsOneWidget);
      expect(find.text('Dar de baja'), findsNothing);
    });
  });
}
