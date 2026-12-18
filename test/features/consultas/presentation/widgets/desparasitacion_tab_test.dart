import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/presentation/widgets/desparasitacion_tab.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';

const _mascotaId = 'm1';

Consulta _desparasitacion({
  String id = 'c1',
  required String producto,
  required DateTime fechaAplicacion,
  DateTime? proximaDosis,
  bool activa = true,
  TipoEvento tipo = TipoEvento.desparasitacion,
}) {
  return Consulta(
    id: id,
    mascotaId: _mascotaId,
    fechaConsulta: fechaAplicacion,
    motivo: 'Desparasitación',
    veterinario: 'Dr. García',
    adjuntos: const [],
    estado: ConsultaEstado.finalizada,
    activa: activa,
    fechaAlta: fechaAplicacion,
    tipoEvento: tipo,
    productoDesparasitante: producto,
    fechaVencimientoDesparasitacion: proximaDosis,
  );
}

List<Override> _overrides(List<Consulta> consultas) => [
      consultasByMascotaProvider(_mascotaId)
          .overrideWith((ref) async => consultas),
      configuracionProvider.overrideWith(
        (ref) async => const ConfiguracionRecordatorios(),
      ),
    ];

Widget _app(List<Consulta> consultas) {
  return ProviderScope(
    overrides: _overrides(consultas),
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        body: DesparasitacionTab(mascotaId: _mascotaId),
      ),
    ),
  );
}

void main() {
  final now = DateTime.now();

  group('DesparasitacionTab — estado vacío', () {
    testWidgets('muestra el CTA para registrar la primera desparasitación',
        (tester) async {
      await tester.pumpWidget(_app(const []));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('desparasitacion_vacia')), findsOneWidget);
      expect(find.text('No hay desparasitaciones registradas'), findsOneWidget);
      expect(find.text('Registrar desparasitación'), findsOneWidget);
    });

    testWidgets('el CTA navega al formulario de consulta de la mascota',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const Scaffold(
              body: DesparasitacionTab(mascotaId: _mascotaId),
            ),
          ),
          GoRoute(
            path: '/consultas/nueva',
            builder: (_, state) => Scaffold(
              body: Text('form:${state.extra}'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: _overrides(const []),
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Registrar desparasitación'));
      await tester.pumpAndSettle();

      expect(find.text('form:$_mascotaId'), findsOneWidget);
    });
  });

  group('DesparasitacionTab — carnet', () {
    testWidgets('agrupa las dosis y muestra producto, fechas y estado',
        (tester) async {
      await tester.pumpWidget(_app([
        _desparasitacion(
          id: 'rabia',
          producto: 'Bravecto',
          fechaAplicacion: now.subtract(const Duration(days: 400)),
          proximaDosis: now.add(const Duration(days: 60)),
        ),
        _desparasitacion(
          id: 'moquillo',
          producto: 'NexGard',
          fechaAplicacion: now.subtract(const Duration(days: 300)),
          proximaDosis: now.add(const Duration(days: 10)),
        ),
        _desparasitacion(
          id: 'parvo',
          producto: 'Drontal',
          fechaAplicacion: now.subtract(const Duration(days: 200)),
          proximaDosis: now.subtract(const Duration(days: 1)),
        ),
        _desparasitacion(
          id: 'lepto',
          producto: 'Advocate',
          fechaAplicacion: now.subtract(const Duration(days: 100)),
        ),
      ]));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lista_desparasitacion')), findsOneWidget);
      expect(find.text('Próximas'), findsOneWidget);
      expect(find.text('Vencidas'), findsOneWidget);
      expect(find.text('Al día'), findsNWidgets(2));
      expect(find.text('Sin fecha'), findsNWidgets(2));

      expect(find.text('Bravecto'), findsOneWidget);
      expect(find.text('NexGard'), findsOneWidget);
      expect(find.text('Drontal'), findsOneWidget);
      expect(find.text('Advocate'), findsOneWidget);

      expect(find.text('Próxima'), findsOneWidget);
      expect(find.text('Vencida'), findsOneWidget);
      expect(find.textContaining('Aplicada:'), findsNWidgets(4));
      expect(find.textContaining('Refuerzo:'), findsNWidgets(3));
      expect(find.text('Sin refuerzo programado'), findsOneWidget);
    });

    testWidgets('ignora consultas inactivas o que no son desparasitación',
        (tester) async {
      await tester.pumpWidget(_app([
        _desparasitacion(
          id: 'inactiva',
          producto: 'Bravecto',
          fechaAplicacion: now.subtract(const Duration(days: 60)),
          activa: false,
        ),
        _desparasitacion(
          id: 'otro-tipo',
          producto: 'NexGard',
          fechaAplicacion: now.subtract(const Duration(days: 30)),
          tipo: TipoEvento.consultaGeneral,
        ),
      ]));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('desparasitacion_vacia')), findsOneWidget);
      expect(find.text('Bravecto'), findsNothing);
      expect(find.text('NexGard'), findsNothing);
    });

    testWidgets('conserva solo la última aplicación por producto',
        (tester) async {
      await tester.pumpWidget(_app([
        _desparasitacion(
          id: 'viejo',
          producto: 'Bravecto',
          fechaAplicacion: DateTime(2026, 1, 1),
          proximaDosis: DateTime(2026, 1, 10),
        ),
        _desparasitacion(
          id: 'nuevo',
          producto: 'Bravecto',
          fechaAplicacion: DateTime(2026, 6, 1),
          proximaDosis: DateTime(2026, 12, 30),
        ),
      ]));
      await tester.pumpAndSettle();

      expect(find.text('Bravecto'), findsOneWidget);
      expect(find.byKey(const Key('desparasitacion_nuevo')), findsOneWidget);
      expect(find.byKey(const Key('desparasitacion_viejo')), findsNothing);
    });

    testWidgets('muestra un indicador de carga mientras resuelven las consultas',
        (tester) async {
      final container = ProviderContainer(
        overrides: [
          consultasByMascotaProvider(_mascotaId).overrideWith(
            (ref) => Completer<List<Consulta>>().future,
          ),
          configuracionProvider.overrideWith(
            (ref) async => const ConfiguracionRecordatorios(),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: DesparasitacionTab(mascotaId: _mascotaId),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('muestra un mensaje de error cuando falla la carga',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            consultasByMascotaProvider(_mascotaId).overrideWith(
              (ref) => Future.error('fallo de red'),
            ),
            configuracionProvider.overrideWith(
              (ref) async => const ConfiguracionRecordatorios(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(
              body: DesparasitacionTab(mascotaId: _mascotaId),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Error al cargar desparasitaciones'),
        findsOneWidget,
      );
    });
  });
}
