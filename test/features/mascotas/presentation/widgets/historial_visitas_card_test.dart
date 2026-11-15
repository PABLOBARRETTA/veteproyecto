import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_detail_page.dart';
import 'package:veteproyecto/features/mascotas/domain/models/visita_cliente.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/widgets/historial_visitas_card.dart';

const _clienteId = 'prop-1';

final _visitaTurno = VisitaCliente(
  id: 'turno-1',
  tipo: TipoVisitaCliente.turno,
  fecha: DateTime(2026, 3, 10, 9, 30),
  mascotaId: 'mascota-1',
  mascotaNombre: 'Firulais',
  titulo: 'Control anual',
  estado: 'Confirmado',
  referenciaId: 'turno-1',
);

final _visitaConsulta = VisitaCliente(
  id: 'consulta-1',
  tipo: TipoVisitaCliente.consulta,
  fecha: DateTime(2026, 2, 1, 11),
  mascotaId: 'mascota-2',
  mascotaNombre: 'Michi',
  titulo: 'Vacuna antirrábica',
  estado: 'Finalizada',
  referenciaId: 'consulta-1',
);

GoRouter _router() => GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(
            body: SingleChildScrollView(
              child: HistorialVisitasCard(propietarioId: _clienteId),
            ),
          ),
        ),
        GoRoute(
          path: '/agenda/:id',
          builder: (_, state) => Scaffold(
            body: Center(
              child: Text('agenda:${state.pathParameters['id']}'),
            ),
          ),
        ),
        GoRoute(
          path: '/mascotas/:id',
          builder: (_, state) => Scaffold(
            body: Center(
              child: Text('mascota:${state.pathParameters['id']}'),
            ),
          ),
        ),
      ],
    );

Widget _app({
  required List<Override> overrides,
  GoRouter? router,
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
            home: const Scaffold(
              body: SingleChildScrollView(
                child: HistorialVisitasCard(propietarioId: _clienteId),
              ),
            ),
          ),
  );
}

void main() {
  group('HistorialVisitasCard', () {
    testWidgets('muestra loading mientras carga', (tester) async {
      final completer = Completer<List<VisitaCliente>>();

      await tester.pumpWidget(
        _app(
          overrides: [
            historialVisitasClienteProvider(_clienteId)
                .overrideWith((ref) => completer.future),
          ],
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const Key('historial-visitas-loading')),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(const []);
      await tester.pumpAndSettle();
    });

    testWidgets('muestra error y reintenta la carga', (tester) async {
      var calls = 0;

      await tester.pumpWidget(
        _app(
          overrides: [
            historialVisitasClienteProvider(_clienteId).overrideWith((ref) async {
              calls++;
              if (calls == 1) {
                throw Exception('fallo simulado');
              }
              return [_visitaTurno];
            }),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('historial-visitas-error')), findsOneWidget);
      expect(
        find.text('Error al cargar el historial de visitas'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('historial-visitas-retry')));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('Control anual'), findsOneWidget);
      expect(find.byKey(const Key('historial-visitas-error')), findsNothing);
    });

    testWidgets('muestra vacío cuando el cliente no tiene visitas',
        (tester) async {
      await tester.pumpWidget(
        _app(
          overrides: [
            historialVisitasClienteProvider(_clienteId)
                .overrideWith((ref) async => <VisitaCliente>[]),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('historial-visitas-empty')), findsOneWidget);
      expect(find.text('Sin visitas registradas'), findsOneWidget);
    });

    testWidgets('lista fecha, mascota, tipo y estado de cada visita',
        (tester) async {
      await tester.pumpWidget(
        _app(
          overrides: [
            historialVisitasClienteProvider(_clienteId)
                .overrideWith((ref) async => [_visitaTurno, _visitaConsulta]),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Control anual'), findsOneWidget);
      expect(find.text('Vacuna antirrábica'), findsOneWidget);
      expect(find.textContaining('10/03/2026'), findsOneWidget);
      expect(find.textContaining('Firulais'), findsOneWidget);
      expect(find.textContaining('Turno'), findsOneWidget);
      expect(find.text('Confirmado'), findsOneWidget);
      expect(find.textContaining('Consulta'), findsOneWidget);
      expect(find.text('Finalizada'), findsOneWidget);
    });
  });

  group('HistorialVisitasCard — navegación', () {
    testWidgets('turno navega a /agenda/:id', (tester) async {
      await tester.pumpWidget(
        _app(
          overrides: [
            historialVisitasClienteProvider(_clienteId)
                .overrideWith((ref) async => [_visitaTurno]),
          ],
          router: _router(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('historial-visita-turno-turno-1')),
      );
      await tester.pumpAndSettle();

      expect(find.text('agenda:turno-1'), findsOneWidget);
    });

    testWidgets('consulta abre ConsultaDetailPage', (tester) async {
      await tester.pumpWidget(
        _app(
          overrides: [
            historialVisitasClienteProvider(_clienteId)
                .overrideWith((ref) async => [_visitaConsulta]),
            consultaDetailProvider('consulta-1')
                .overrideWith((ref) async => null),
          ],
          router: _router(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('historial-visita-consulta-consulta-1')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ConsultaDetailPage), findsOneWidget);
    });

    testWidgets('acceso a mascota navega a /mascotas/:id', (tester) async {
      await tester.pumpWidget(
        _app(
          overrides: [
            historialVisitasClienteProvider(_clienteId)
                .overrideWith((ref) async => [_visitaTurno]),
          ],
          router: _router(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(
          const Key('historial-visita-mascota-turno-turno-1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('mascota:mascota-1'), findsOneWidget);
    });
  });
}
