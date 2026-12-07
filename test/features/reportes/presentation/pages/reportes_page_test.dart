import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_dashboard.dart';
import 'package:veteproyecto/features/reportes/presentation/pages/reportes_page.dart';
import 'package:veteproyecto/features/reportes/presentation/providers/reportes_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';

ResumenDashboard _resumen({
  int pacientesActivos = 0,
  int pacientesNuevos = 0,
  int consultas = 0,
  int vacunas = 0,
  int atendidos = 0,
  int cancelados = 0,
  int ausentes = 0,
  int pendientes = 0,
  int confirmados = 0,
  List<PuntoSerieMensual>? serieMensual,
  Map<TipoEvento, int>? consultasPorTipo,
}) {
  return ResumenDashboard(
    periodo: PeriodoReporte.mesActual(ahora: DateTime(2026, 11, 16)),
    pacientesActivos: pacientesActivos,
    pacientesNuevos: pacientesNuevos,
    consultas: consultas,
    vacunasAplicadas: vacunas,
    turnosPorEstado: {
      TurnoEstado.pendiente: pendientes,
      TurnoEstado.confirmado: confirmados,
      TurnoEstado.cancelado: cancelados,
      TurnoEstado.atendido: atendidos,
      TurnoEstado.ausente: ausentes,
    },
    consultasPorTipo:
        consultasPorTipo ?? {for (final tipo in TipoEvento.values) tipo: 0},
    serieMensual: serieMensual ??
        [
          PuntoSerieMensual(
            mes: DateTime(2026, 11, 1),
            consultas: consultas,
            pacientesNuevos: pacientesNuevos,
          ),
        ],
  );
}

Future<void> _pumpPage(
  WidgetTester tester, {
  required List<Override> overrides,
}) async {
  tester.view.physicalSize = const Size(1000, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: const ReportesPage(),
      ),
    ),
  );
}

void main() {
  testWidgets('muestra los 7 KPIs con sus valores (REQ-103)', (tester) async {
    await _pumpPage(
      tester,
      overrides: [
        dashboardReportesProvider.overrideWith(
          (ref) async => _resumen(
            pacientesActivos: 12,
            pacientesNuevos: 4,
            consultas: 5,
            vacunas: 2,
            atendidos: 3,
            cancelados: 1,
            ausentes: 1,
          ),
        ),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('kpi_grid')), findsOneWidget);

    void esperarKpi(String key, String valor) {
      expect(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.text(valor),
        ),
        findsOneWidget,
        reason: '$key debería mostrar $valor',
      );
    }

    esperarKpi('kpi_pacientes_activos', '12');
    esperarKpi('kpi_pacientes_nuevos', '4');
    esperarKpi('kpi_consultas', '5');
    esperarKpi('kpi_turnos_atendidos', '3');
    esperarKpi('kpi_turnos_cancelados', '1');
    esperarKpi('kpi_turnos_ausentes', '1');
    esperarKpi('kpi_vacunas', '2');
  });

  testWidgets('estado vacío muestra el mensaje y deja usar el selector '
      '(REQ-103/REQ-108)', (tester) async {
    await _pumpPage(
      tester,
      overrides: [
        dashboardReportesProvider.overrideWith((ref) async => _resumen()),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('reportes_vacio')), findsOneWidget);
    expect(
      find.text('No hay actividad en el período seleccionado'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('kpi_consultas')),
        matching: find.text('0'),
      ),
      findsOneWidget,
    );

    final rangoAntes = tester
        .widget<Text>(find.byKey(const Key('periodo_rango_visible')))
        .data;

    await tester.tap(find.byKey(const Key('periodo_chip_ultimos3Meses')));
    await tester.pumpAndSettle();

    final rangoDespues = tester
        .widget<Text>(find.byKey(const Key('periodo_rango_visible')))
        .data;
    expect(rangoDespues, isNot(rangoAntes));
  });

  testWidgets('muestra carga mientras calcula (REQ-108)', (tester) async {
    final completer = Completer<ResumenDashboard>();

    await _pumpPage(
      tester,
      overrides: [
        dashboardReportesProvider.overrideWith((ref) => completer.future),
      ],
    );
    await tester.pump();

    expect(find.byKey(const Key('reportes_loading')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(_resumen());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('kpi_grid')), findsOneWidget);
  });

  testWidgets('error muestra "Reintentar" y reintenta el cálculo (REQ-108)',
      (tester) async {
    var intentos = 0;

    await _pumpPage(
      tester,
      overrides: [
        dashboardReportesProvider.overrideWith((ref) async {
          intentos++;
          if (intentos == 1) throw Exception('fallo de prueba');
          return _resumen(consultas: 7);
        }),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('reportes_error')), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_reintentar')));
    await tester.pumpAndSettle();

    expect(intentos, 2);
    expect(
      find.descendant(
        of: find.byKey(const Key('kpi_consultas')),
        matching: find.text('7'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('muestra los 4 gráficos con datos (REQ-104..107)',
      (tester) async {
    await _pumpPage(
      tester,
      overrides: [
        dashboardReportesProvider.overrideWith(
          (ref) async => _resumen(
            consultas: 5,
            pacientesNuevos: 3,
            atendidos: 2,
            cancelados: 1,
            ausentes: 1,
            consultasPorTipo: {
              TipoEvento.consultaGeneral: 3,
              TipoEvento.vacunacion: 2,
              TipoEvento.cirugia: 1,
              TipoEvento.desparasitacion: 0,
            },
            serieMensual: [
              PuntoSerieMensual(
                mes: DateTime(2026, 9, 1),
                consultas: 2,
                pacientesNuevos: 1,
              ),
              PuntoSerieMensual(
                mes: DateTime(2026, 10, 1),
                consultas: 0,
                pacientesNuevos: 0,
              ),
              PuntoSerieMensual(
                mes: DateTime(2026, 11, 1),
                consultas: 3,
                pacientesNuevos: 2,
              ),
            ],
          ),
        ),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chart_consultas')), findsOneWidget);
    expect(find.byKey(const Key('chart_turnos_estado')), findsOneWidget);
    expect(find.byKey(const Key('chart_pacientes')), findsOneWidget);
    expect(find.byKey(const Key('chart_tipos_evento')), findsOneWidget);

    expect(find.byType(LineChart), findsOneWidget);
    expect(find.byType(PieChart), findsOneWidget);
    expect(find.byType(BarChart), findsNWidgets(2));

    expect(find.text('Sin datos en el período'), findsNothing);
  });

  testWidgets('sin actividad muestra placeholders en los 4 gráficos '
      '(REQ-105/REQ-108)', (tester) async {
    await _pumpPage(
      tester,
      overrides: [
        dashboardReportesProvider.overrideWith((ref) async => _resumen()),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('reportes_vacio')), findsOneWidget);
    expect(find.text('Sin datos en el período'), findsNWidgets(4));
    expect(find.byType(LineChart), findsNothing);
    expect(find.byType(PieChart), findsNothing);
    expect(find.byType(BarChart), findsNothing);
  });

  testWidgets('recalcula los gráficos al cambiar de período '
      '(REQ-101/REQ-109)', (tester) async {
    await _pumpPage(
      tester,
      overrides: [
        dashboardReportesProvider.overrideWith((ref) async {
          final periodo = ref.watch(periodoReporteProvider);
          final enTresMeses = periodo.preset == PresetPeriodo.ultimos3Meses;
          return _resumen(
            consultas: enTresMeses ? 9 : 1,
            serieMensual: [
              PuntoSerieMensual(
                mes: DateTime(2026, 11, 1),
                consultas: enTresMeses ? 9 : 1,
                pacientesNuevos: 0,
              ),
            ],
          );
        }),
      ],
    );
    await tester.pumpAndSettle();

    LineChart grafico() => tester.widget<LineChart>(find.byType(LineChart));
    expect(grafico().data.lineBarsData.first.spots.first.y, 1);

    await tester.tap(find.byKey(const Key('periodo_chip_ultimos3Meses')));
    await tester.pumpAndSettle();

    expect(grafico().data.lineBarsData.first.spots.first.y, 9);
  });
}
