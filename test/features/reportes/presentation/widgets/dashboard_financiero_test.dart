import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_financiero.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/dashboard_financiero.dart';

ResumenFinanciero _resumen({
  double ingresos = 1500,
  double egresos = 200,
  Map<MedioPago, double>? medios,
  List<AtencionProfesional> atenciones = const [],
  ResumenComprobantes comprobantes = const ResumenComprobantes(),
  int sesiones = 0,
  double diferencia = 0,
}) {
  return ResumenFinanciero(
    periodo: PeriodoReporte.mesActual(ahora: DateTime(2026, 11, 16)),
    ingresosTotales: ingresos,
    egresosTotales: egresos,
    ingresosPorMedioPago: medios ??
        const {MedioPago.efectivo: 1000, MedioPago.tarjetaDebito: 500},
    atencionesPorProfesional: atenciones,
    comprobantes: comprobantes,
    sesionesCajaCerradas: sesiones,
    diferenciaArqueo: diferencia,
  );
}

Future<void> _pump(WidgetTester tester, ResumenFinanciero resumen) async {
  tester.view.physicalSize = const Size(1000, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: DashboardFinanciero(resumen: resumen),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra KPIs, torta de medios de pago y barras por profesional',
      (tester) async {
    await _pump(
      tester,
      _resumen(
        atenciones: const [
          AtencionProfesional(
            profesionalId: 'u1',
            nombre: 'Dra. Gómez',
            atenciones: 2,
            montoCobrado: 1000,
          ),
          AtencionProfesional(
            profesionalId: 'u2',
            nombre: 'Dr. Pérez',
            atenciones: 1,
            montoCobrado: 700,
          ),
        ],
        comprobantes: const ResumenComprobantes(
          total: 4,
          pagadas: 2,
          pendientes: 1,
          anuladas: 1,
          montoPagado: 1700,
          montoPendiente: 300,
        ),
        sesiones: 2,
        diferencia: 30,
      ),
    );

    expect(find.byKey(const Key('financiero_kpi_grid')), findsOneWidget);
    expect(find.byKey(const Key('financiero_kpi_ingresos')), findsOneWidget);
    expect(find.byKey(const Key('financiero_kpi_balance')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('financiero_kpi_ingresos')),
        matching: find.textContaining('1.500'),
      ),
      findsOneWidget,
    );

    expect(find.byType(PieChart), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);

    expect(find.byKey(const Key('financiero_comprobantes')), findsOneWidget);
    expect(find.text('Pagadas'), findsOneWidget);
    expect(find.text('Pendientes'), findsOneWidget);
    expect(find.text('Anuladas'), findsOneWidget);
  });

  testWidgets('sin datos muestra placeholders y aviso de período vacío',
      (tester) async {
    await _pump(
      tester,
      _resumen(
        ingresos: 0,
        egresos: 0,
        medios: const {MedioPago.efectivo: 0},
      ),
    );

    expect(find.byKey(const Key('financiero_vacio')), findsOneWidget);
    expect(find.text('Sin datos en el período'), findsNWidgets(2));
    expect(find.byType(PieChart), findsNothing);
    expect(find.byType(BarChart), findsNothing);
  });
}
