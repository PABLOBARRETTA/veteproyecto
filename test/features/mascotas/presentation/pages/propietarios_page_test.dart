import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/list_propietarios_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/propietarios_query.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/propietarios_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

class _FakeListPropietariosUseCase implements ListPropietariosUseCase {
  final List<Propietario> propietarios;
  final List<PropietariosQuery> calls = [];

  _FakeListPropietariosUseCase({required this.propietarios});

  @override
  Future<PagedPropietarios> call(PropietariosQuery query) async {
    calls.add(query);
    return queryPropietarios(propietarios: propietarios, query: query);
  }
}

Propietario _propietario({
  required String id,
  required String nombre,
  required String apellido,
  bool estado = true,
  String? dni,
}) {
  return Propietario(
    id: id,
    nombre: nombre,
    apellido: apellido,
    telefono: '555',
    dni: dni,
    estado: estado,
    fechaAlta: DateTime(2024, 1, 1),
    fechaBaja: estado ? null : DateTime(2025, 2, 1),
  );
}

List<Propietario> _many(int count) {
  return List.generate(
    count,
    (i) => _propietario(
      id: 'id-$i',
      nombre: 'Propietario ${i.toString().padLeft(2, '0')}',
      apellido: 'Pérez',
    ),
  );
}

Widget _buildPage({
  required _FakeListPropietariosUseCase useCase,
  GoRouter? router,
}) {
  final child = router != null
      ? MaterialApp.router(
          theme: AppTheme.darkTheme,
          routerConfig: router,
        )
      : MaterialApp(
          theme: AppTheme.darkTheme,
          home: const PropietariosPage(),
        );

  return ProviderScope(
    overrides: [
      listPropietariosUseCaseProvider.overrideWith((ref) => useCase),
    ],
    child: child,
  );
}

GoRouter _routerWithDetail({String detailText = 'detalle'}) {
  return GoRouter(
    initialLocation: '/propietarios',
    routes: [
      GoRoute(
        path: '/propietarios',
        builder: (_, __) => const PropietariosPage(),
        routes: [
          GoRoute(
            path: 'nuevo',
            builder: (_, __) =>
                const Scaffold(body: Center(child: Text('nuevo-form'))),
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) => Scaffold(
              body: Center(
                child: Text('$detailText:${state.pathParameters['id']}'),
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

void main() {
  group('PropietariosPage — REQ-007 paginación', () {
    testWidgets('muestra la primera página y navega a la siguiente',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final useCase = _FakeListPropietariosUseCase(propietarios: _many(25));

      await tester.pumpWidget(_buildPage(useCase: useCase));
      await tester.pumpAndSettle();

      expect(find.text('Clientes'), findsOneWidget);
      expect(find.text('Propietario 00 Pérez'), findsOneWidget);
      expect(find.text('Propietario 19 Pérez'), findsOneWidget);
      expect(find.text('Propietario 20 Pérez'), findsNothing);
      expect(find.text('Mostrando 1-20 de 25'), findsOneWidget);
      expect(find.text('Página 1 de 2'), findsOneWidget);

      await tester.tap(find.byKey(const Key('pagina-siguiente')));
      await tester.pumpAndSettle();

      expect(find.text('Propietario 20 Pérez'), findsOneWidget);
      expect(find.text('Propietario 24 Pérez'), findsOneWidget);
      expect(find.text('Propietario 00 Pérez'), findsNothing);
      expect(find.text('Mostrando 21-25 de 25'), findsOneWidget);
      expect(find.text('Página 2 de 2'), findsOneWidget);

      await tester.tap(find.byKey(const Key('pagina-primera')));
      await tester.pumpAndSettle();

      expect(find.text('Propietario 00 Pérez'), findsOneWidget);
      expect(find.text('Página 1 de 2'), findsOneWidget);
    });

    testWidgets('la última página navega hacia atrás', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final useCase = _FakeListPropietariosUseCase(propietarios: _many(25));

      await tester.pumpWidget(_buildPage(useCase: useCase));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('pagina-ultima')));
      await tester.pumpAndSettle();

      expect(find.text('Página 2 de 2'), findsOneWidget);
      expect(find.text('Propietario 24 Pérez'), findsOneWidget);

      await tester.tap(find.byKey(const Key('pagina-anterior')));
      await tester.pumpAndSettle();

      expect(find.text('Página 1 de 2'), findsOneWidget);
      expect(find.text('Propietario 00 Pérez'), findsOneWidget);
    });
  });

  group('PropietariosPage — REQ-006 filtro de inactivos', () {
    testWidgets('el toggle incluye inactivos marcando el estado', (tester) async {
      final useCase = _FakeListPropietariosUseCase(
        propietarios: [
          _propietario(id: 'activa', nombre: 'Ana', apellido: 'Gómez'),
          _propietario(id: 'baja', nombre: 'Baja', apellido: 'López', estado: false),
        ],
      );

      await tester.pumpWidget(_buildPage(useCase: useCase));
      await tester.pumpAndSettle();

      expect(find.text('Ana Gómez'), findsOneWidget);
      expect(find.text('Baja López'), findsNothing);
      expect(useCase.calls.last.showInactive, isFalse);

      await tester.tap(find.byKey(const Key('toggle-inactivos')));
      await tester.pumpAndSettle();

      expect(find.text('Baja López'), findsOneWidget);
      expect(find.widgetWithText(VeteChip, 'Inactivo'), findsOneWidget);
      expect(useCase.calls.last.showInactive, isTrue);
    });
  });

  group('PropietariosPage — REQ-005 búsqueda con debounce', () {
    testWidgets('no busca hasta que pasan 300ms y exige 2 caracteres',
        (tester) async {
      final useCase = _FakeListPropietariosUseCase(
        propietarios: [
          _propietario(id: 'max', nombre: 'Max', apellido: 'Sosa'),
          _propietario(id: 'maxima', nombre: 'Máxima', apellido: 'Ruiz'),
          _propietario(id: 'luna', nombre: 'Luna', apellido: 'Díaz'),
        ],
      );

      await tester.pumpWidget(_buildPage(useCase: useCase));
      await tester.pumpAndSettle();

      final initialCalls = useCase.calls.length;
      final searchField = find.byKey(const Key('propietarios-search-field'));

      await tester.enterText(searchField, 'm');
      await tester.pump(const Duration(milliseconds: 200));
      expect(useCase.calls.length, initialCalls);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(useCase.calls.last.search, '');

      await tester.enterText(searchField, 'ma');
      await tester.pump(const Duration(milliseconds: 200));
      expect(useCase.calls.last.search, '');
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();

      expect(useCase.calls.last.search, 'ma');
      expect(find.text('Max Sosa'), findsOneWidget);
      expect(find.text('Máxima Ruiz'), findsOneWidget);
      expect(find.text('Luna Díaz'), findsNothing);
    });

    testWidgets('busca por apellido de forma parcial', (tester) async {
      final useCase = _FakeListPropietariosUseCase(
        propietarios: [
          _propietario(id: 'juan', nombre: 'Juan', apellido: 'Pérez'),
          _propietario(id: 'ana', nombre: 'Ana', apellido: 'Gómez'),
        ],
      );

      await tester.pumpWidget(_buildPage(useCase: useCase));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('propietarios-search-field')),
        'pé',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('Juan Pérez'), findsOneWidget);
      expect(find.text('Ana Gómez'), findsNothing);
    });

    testWidgets('sin resultados muestra el mensaje vacío y se puede limpiar',
        (tester) async {
      final useCase = _FakeListPropietariosUseCase(
        propietarios: [
          _propietario(id: 'juan', nombre: 'Juan', apellido: 'Pérez'),
        ],
      );

      await tester.pumpWidget(_buildPage(useCase: useCase));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('propietarios-search-field')),
        'zzz',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('No hay clientes registrados'), findsOneWidget);

      await tester.tap(find.byTooltip('Limpiar búsqueda'));
      await tester.pumpAndSettle();

      expect(find.text('Juan Pérez'), findsOneWidget);
      expect(useCase.calls.last.search, '');
    });
  });

  group('PropietariosPage — REQ-001 navegación', () {
    testWidgets('tocar una fila navega al detalle del propietario',
        (tester) async {
      final useCase = _FakeListPropietariosUseCase(
        propietarios: [
          _propietario(id: 'prop-1', nombre: 'Juan', apellido: 'Pérez'),
        ],
      );

      await tester.pumpWidget(
        _buildPage(useCase: useCase, router: _routerWithDetail()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Juan Pérez'));
      await tester.pumpAndSettle();

      expect(find.text('detalle:prop-1'), findsOneWidget);
    });

    testWidgets('el botón de alta navega al formulario', (tester) async {
      final useCase =
          _FakeListPropietariosUseCase(propietarios: const []);

      await tester.pumpWidget(
        _buildPage(useCase: useCase, router: _routerWithDetail()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(find.text('nuevo-form'), findsOneWidget);
    });
  });

  group('PropietariosPage — estado vacío', () {
    testWidgets('sin datos muestra el mensaje base', (tester) async {
      final useCase = _FakeListPropietariosUseCase(propietarios: const []);

      await tester.pumpWidget(_buildPage(useCase: useCase));
      await tester.pumpAndSettle();

      expect(find.text('No hay clientes registrados'), findsOneWidget);
    });
  });
}
