import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/list_mascotas_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/mascotas_query.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/mascotas_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

class _FakeListMascotasUseCase implements ListMascotasUseCase {
  final List<Mascota> mascotas;
  final Map<String, Propietario> propietarios;
  final List<MascotasQuery> calls = [];

  _FakeListMascotasUseCase({
    required this.mascotas,
    this.propietarios = const {},
  });

  @override
  Future<PagedMascotas> call(MascotasQuery query) async {
    calls.add(query);
    return queryMascotas(
      mascotas: mascotas,
      query: query,
      propietariosById: propietarios,
    );
  }
}

Mascota _mascota({
  required String id,
  required String nombre,
  String propietarioId = 'p1',
  bool estado = true,
  Especie especie = Especie.perro,
  String? raza,
}) {
  return Mascota(
    id: id,
    nombre: nombre,
    especie: especie,
    raza: raza,
    sexo: Sexo.macho,
    propietarioId: propietarioId,
    estado: estado,
    fechaAlta: DateTime(2025, 1, 1),
    fechaBaja: estado ? null : DateTime(2025, 2, 1),
  );
}

List<Mascota> _many(int count) {
  return List.generate(
    count,
    (i) => _mascota(
      id: 'id-$i',
      nombre: 'Mascota ${i.toString().padLeft(2, '0')}',
    ),
  );
}

Propietario _propietario({
  required String id,
  required String nombre,
  required String apellido,
}) {
  return Propietario(
    id: id,
    nombre: nombre,
    apellido: apellido,
    telefono: '555',
    fechaAlta: DateTime(2024, 1, 1),
  );
}

Widget _buildPage({
  required _FakeListMascotasUseCase useCase,
  required List<Propietario> propietarios,
  GoRouter? router,
}) {
  final overrides = [
    listMascotasUseCaseProvider.overrideWith((ref) => useCase),
    propietariosListProvider.overrideWith((ref) async => propietarios),
  ];

  if (router != null) {
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        theme: AppTheme.darkTheme,
        routerConfig: router,
      ),
    );
  }

  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      home: const MascotasPage(),
    ),
  );
}

void main() {
  group('MascotasPage — REQ-007 paginación', () {
    testWidgets('muestra la primera página y navega a la siguiente',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final useCase = _FakeListMascotasUseCase(mascotas: _many(25));

      await tester.pumpWidget(
        _buildPage(useCase: useCase, propietarios: const []),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mascota 00'), findsOneWidget);
      expect(find.text('Mascota 20'), findsNothing);
      expect(find.text('Mostrando 1-20 de 25'), findsOneWidget);
      expect(find.text('Página 1 de 2'), findsOneWidget);

      await tester.tap(find.byKey(const Key('pagina-siguiente')));
      await tester.pumpAndSettle();

      expect(find.text('Mascota 20'), findsOneWidget);
      expect(find.text('Mascota 00'), findsNothing);
      expect(find.text('Mostrando 21-25 de 25'), findsOneWidget);
      expect(find.text('Página 2 de 2'), findsOneWidget);

      await tester.tap(find.byKey(const Key('pagina-primera')));
      await tester.pumpAndSettle();

      expect(find.text('Mascota 00'), findsOneWidget);
      expect(find.text('Página 1 de 2'), findsOneWidget);
    });
  });

  group('MascotasPage — REQ-008 filtro e inactivas', () {
    testWidgets('el toggle incluye mascotas inactivas', (tester) async {
      final useCase = _FakeListMascotasUseCase(
        mascotas: [
          _mascota(id: 'activa', nombre: 'Rex'),
          _mascota(id: 'baja', nombre: 'Baja', estado: false),
        ],
      );

      await tester.pumpWidget(
        _buildPage(useCase: useCase, propietarios: const []),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rex'), findsOneWidget);
      expect(find.text('Baja'), findsNothing);

      await tester.tap(find.byKey(const Key('toggle-inactivas')));
      await tester.pumpAndSettle();

      expect(find.text('Baja'), findsOneWidget);
      expect(useCase.calls.last.showInactive, isTrue);
    });

    testWidgets('el filtro por propietario muestra conteo y se puede limpiar',
        (tester) async {
      final juan = _propietario(id: 'p1', nombre: 'Juan', apellido: 'Pérez');
      final maria = _propietario(id: 'p2', nombre: 'María', apellido: 'López');
      final useCase = _FakeListMascotasUseCase(
        mascotas: [
          _mascota(id: 'a', nombre: 'Rex', propietarioId: 'p1'),
          _mascota(id: 'b', nombre: 'Luna', propietarioId: 'p1'),
          _mascota(id: 'c', nombre: 'Milo', propietarioId: 'p2'),
        ],
        propietarios: {'p1': juan, 'p2': maria},
      );

      await tester.pumpWidget(
        _buildPage(useCase: useCase, propietarios: [juan, maria]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Todos los clientes'), findsOneWidget);
      expect(
        find.text('Buscar por nombre, ID o cliente...'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('filtro-propietario')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Juan Pérez').last);
      await tester.pumpAndSettle();

      expect(find.text('Mostrando 2 mascotas de Juan Pérez'), findsOneWidget);
      expect(find.text('Rex'), findsOneWidget);
      expect(find.text('Luna'), findsOneWidget);
      expect(find.text('Milo'), findsNothing);
      expect(useCase.calls.last.propietarioId, 'p1');

      await tester.tap(find.byKey(const Key('quitar-filtro-propietario')));
      await tester.pumpAndSettle();

      expect(find.text('Milo'), findsOneWidget);
      expect(find.text('Mostrando 3 de 3'), findsOneWidget);
      expect(useCase.calls.last.propietarioId, isNull);
    });
  });

  group('MascotasPage — REQ-010/011/012 búsqueda con debounce', () {
    testWidgets('no busca hasta que pasan 300ms y exige 2 caracteres',
        (tester) async {
      final useCase = _FakeListMascotasUseCase(
        mascotas: [
          _mascota(id: 'max', nombre: 'Max'),
          _mascota(id: 'maximus', nombre: 'Maximus'),
          _mascota(id: 'luna', nombre: 'Luna'),
        ],
      );

      await tester.pumpWidget(
        _buildPage(useCase: useCase, propietarios: const []),
      );
      await tester.pumpAndSettle();

      final initialCalls = useCase.calls.length;
      final searchField = find.byKey(const Key('mascotas-search-field'));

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
      expect(find.text('Max'), findsOneWidget);
      expect(find.text('Maximus'), findsOneWidget);
      expect(find.text('Luna'), findsNothing);
    });

    testWidgets('busca por nombre de propietario', (tester) async {
      final juan = _propietario(id: 'p1', nombre: 'Juan', apellido: 'Pérez');
      final useCase = _FakeListMascotasUseCase(
        mascotas: [_mascota(id: 'a', nombre: 'Rex', propietarioId: 'p1')],
        propietarios: {'p1': juan},
      );

      await tester.pumpWidget(
        _buildPage(useCase: useCase, propietarios: [juan]),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('mascotas-search-field')),
        'pérez',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('Rex'), findsOneWidget);
      expect(useCase.calls.last.search, 'pérez');
    });

    testWidgets('navega al detalle cuando el id coincide exactamente',
        (tester) async {
      final useCase = _FakeListMascotasUseCase(
        mascotas: [_mascota(id: 'abc-123', nombre: 'Rex')],
      );
      final router = GoRouter(
        initialLocation: '/mascotas',
        routes: [
          GoRoute(
            path: '/mascotas',
            builder: (_, __) => const MascotasPage(),
          ),
          GoRoute(
            path: '/mascotas/:id',
            builder: (_, state) =>
                Scaffold(body: Text('detalle:${state.pathParameters['id']}')),
          ),
        ],
      );

      await tester.pumpWidget(
        _buildPage(
          useCase: useCase,
          propietarios: const [],
          router: router,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('mascotas-search-field')),
        'abc-123',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('detalle:abc-123'), findsOneWidget);
    });

    testWidgets('muestra mensaje de vacío al no encontrar por nombre',
        (tester) async {
      final useCase = _FakeListMascotasUseCase(
        mascotas: [_mascota(id: 'a', nombre: 'Rex')],
      );

      await tester.pumpWidget(
        _buildPage(useCase: useCase, propietarios: const []),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('mascotas-search-field')),
        'zzz',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(
        find.text('No se encontraron mascotas con ese nombre'),
        findsOneWidget,
      );
    });
  });

  group('MascotasPage — estado vacío', () {
    testWidgets('sin datos muestra el mensaje base', (tester) async {
      final useCase = _FakeListMascotasUseCase(mascotas: const []);

      await tester.pumpWidget(
        _buildPage(useCase: useCase, propietarios: const []),
      );
      await tester.pumpAndSettle();

      expect(find.text('No hay mascotas registradas'), findsOneWidget);
    });
  });
}
