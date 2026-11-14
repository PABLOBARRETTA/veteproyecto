import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/presentation/widgets/vacunacion_tab.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';

const _mascotaId = 'm1';

Consulta _vacuna({
  required String nombre,
  required DateTime fechaAplicacion,
  DateTime? proximaDosis,
  String? lote,
}) {
  return Consulta.create(
    mascotaId: _mascotaId,
    fechaConsulta: fechaAplicacion,
    motivo: 'Vacunación $nombre',
    veterinario: 'Dr. García',
    tipoEvento: TipoEvento.vacunacion,
    nombreVacuna: nombre,
    loteVacuna: lote,
    fechaVencimientoVacuna: proximaDosis,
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
        body: VacunacionTab(mascotaId: _mascotaId),
      ),
    ),
  );
}

void main() {
  final now = DateTime.now();

  group('VacunacionTab — estado vacío (REQ-040)', () {
    testWidgets('muestra el CTA para registrar la primera vacuna',
        (tester) async {
      await tester.pumpWidget(_app(const []));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('vacunacion_vacia')), findsOneWidget);
      expect(find.text('No hay vacunas registradas'), findsOneWidget);
      expect(find.text('Registrar vacuna'), findsOneWidget);
    });

    testWidgets('el CTA navega al formulario de consulta de la mascota',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const Scaffold(
              body: VacunacionTab(mascotaId: _mascotaId),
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

      await tester.tap(find.text('Registrar vacuna'));
      await tester.pumpAndSettle();

      expect(find.text('form:$_mascotaId'), findsOneWidget);
    });
  });

  group('VacunacionTab — carnet con estados mixtos (REQ-040/041)', () {
    testWidgets('agrupa las dosis y muestra nombre, fechas y estado',
        (tester) async {
      await tester.pumpWidget(_app([
        _vacuna(
          nombre: 'Rabia',
          fechaAplicacion: now.subtract(const Duration(days: 400)),
          proximaDosis: now.add(const Duration(days: 60)),
        ),
        _vacuna(
          nombre: 'Moquillo',
          fechaAplicacion: now.subtract(const Duration(days: 300)),
          proximaDosis: now.add(const Duration(days: 10)),
          lote: 'L-123',
        ),
        _vacuna(
          nombre: 'Parvovirus',
          fechaAplicacion: now.subtract(const Duration(days: 200)),
          proximaDosis: now.subtract(const Duration(days: 1)),
        ),
        _vacuna(
          nombre: 'Leptospira',
          fechaAplicacion: now.subtract(const Duration(days: 100)),
        ),
      ]));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lista_vacunacion')), findsOneWidget);
      expect(find.text('Aplicadas'), findsOneWidget);
      expect(find.text('Próximas'), findsOneWidget);
      expect(find.text('Vencidas'), findsOneWidget);
      expect(find.text('Sin fecha'), findsWidgets);

      expect(find.text('Rabia'), findsOneWidget);
      expect(find.text('Moquillo'), findsOneWidget);
      expect(find.text('Parvovirus'), findsOneWidget);
      expect(find.text('Leptospira'), findsOneWidget);

      expect(find.text('Al día'), findsOneWidget);
      expect(find.text('Próxima'), findsOneWidget);
      expect(find.text('Vencida'), findsOneWidget);
      expect(find.text('Sin próxima dosis'), findsOneWidget);
      expect(find.text('Lote: L-123'), findsOneWidget);
    });
  });
}
