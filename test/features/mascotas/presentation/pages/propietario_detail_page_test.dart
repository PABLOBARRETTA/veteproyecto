import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/propietario_detail_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

void main() {
  group('PropietarioDetailPage Widget Tests', () {
    testWidgets('Shows loading indicator when loading', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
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
        apellido: 'Pérez',
        dni: '12345678',
        direccion: 'Calle Falsa 123',
        telefono: '123456',
        fechaAlta: DateTime.now(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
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
      expect(find.text('12345678'), findsOneWidget);
      expect(find.text('Calle Falsa 123'), findsOneWidget);
    });

    testWidgets('Shows "Sin datos" when DNI is null', (tester) async {
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'Pérez',
        dni: null,
        telefono: '123456',
        fechaAlta: DateTime.now(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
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
        apellido: 'Pérez',
        telefono: '123456',
        fechaAlta: DateTime.now(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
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
        apellido: 'Pérez',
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
          raza: 'Siamés',
          sexo: Sexo.hembra,
          propietarioId: '1',
          fechaAlta: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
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
        apellido: 'Pérez',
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
      final chip = tester.widget<VeteChip>(find.byType(VeteChip));
      expect(chip.type, ChipType.success);
    });

    testWidgets('VeteChip shows error when estado false', (tester) async {
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'Pérez',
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
      final chip = tester.widget<VeteChip>(find.byType(VeteChip));
      expect(chip.type, ChipType.error);
    });

    testWidgets('Tapping mascota navigates to detail', (tester) async {
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'Pérez',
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
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();

      // Verify navigation occurred
      expect(find.text('Mascota Detail: m1'), findsOneWidget);
    });
  });
}
