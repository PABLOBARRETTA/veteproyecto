import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/consultas/domain/repositories/i_consultas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';
import 'package:veteproyecto/features/reportes/domain/usecases/obtener_resumen_dashboard_usecase.dart';
import 'package:veteproyecto/features/reportes/domain/usecases/obtener_serie_mensual_usecase.dart';
import 'package:veteproyecto/features/reportes/presentation/providers/reportes_provider.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';

class MockMascotasRepository extends Mock implements IMascotasRepository {}

class MockTurnosRepository extends Mock implements ITurnosRepository {}

class MockConsultasRepository extends Mock implements IConsultasRepository {}

void main() {
  late MockMascotasRepository mascotas;
  late MockTurnosRepository turnos;
  late MockConsultasRepository consultas;
  late ObtenerResumenDashboardUseCase useCase;

  setUpAll(() {
    registerFallbackValue(DateTime(2000, 1, 1));
  });

  setUp(() {
    mascotas = MockMascotasRepository();
    turnos = MockTurnosRepository();
    consultas = MockConsultasRepository();
    useCase = ObtenerResumenDashboardUseCase(
      mascotas,
      turnos,
      consultas,
      const ObtenerSerieMensualUseCase(),
    );

    when(() => mascotas.getAllIncludingInactive()).thenAnswer((_) async => []);
    when(() => turnos.getTurnosByRangoFecha(any(), any()))
        .thenAnswer((_) async => []);
    when(() => consultas.getByRangoFecha(any(), any()))
        .thenAnswer((_) async => []);
  });

  ProviderContainer crearContainer() {
    final container = ProviderContainer(
      overrides: [
        obtenerResumenDashboardUseCaseProvider.overrideWithValue(useCase),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('periodoReporteProvider arranca en el mes actual', () {
    final container = crearContainer();

    expect(container.read(periodoReporteProvider).preset,
        PresetPeriodo.mesActual);
  });

  test('dashboardReportesProvider calcula el resumen del período vigente',
      () async {
    final container = crearContainer();
    final periodo = container.read(periodoReporteProvider);
    final sub = container.listen(dashboardReportesProvider, (_, __) {});
    addTearDown(sub.close);

    final resumen = await container.read(dashboardReportesProvider.future);

    expect(resumen.periodo, periodo);
    expect(resumen.sinActividad, isTrue);
    verify(() => mascotas.getAllIncludingInactive()).called(1);
    verify(() => consultas.getByRangoFecha(periodo.inicio, periodo.fin))
        .called(1);
    verify(() => turnos.getTurnosByRangoFecha(periodo.inicio, periodo.fin))
        .called(1);
  });

  test('cambiar el período recalcula con el nuevo rango (REQ-101/REQ-109)',
      () async {
    final container = crearContainer();
    final sub = container.listen(dashboardReportesProvider, (_, __) {});
    addTearDown(sub.close);
    await container.read(dashboardReportesProvider.future);

    final nuevo = PeriodoReporte.ultimosMeses(3, ahora: DateTime(2026, 11, 16));
    container.read(periodoReporteProvider.notifier).state = nuevo;

    final resumen = await container.read(dashboardReportesProvider.future);

    expect(resumen.periodo, nuevo);
    expect(resumen.serieMensual, hasLength(3));
    verify(() => consultas.getByRangoFecha(nuevo.inicio, nuevo.fin)).called(1);
    verify(() => turnos.getTurnosByRangoFecha(nuevo.inicio, nuevo.fin))
        .called(1);
  });

  test('propaga el error de lectura como AsyncError (REQ-108)', () async {
    when(() => consultas.getByRangoFecha(any(), any()))
        .thenAnswer((_) async => throw Exception('fallo de lectura'));
    final container = crearContainer();
    final sub = container.listen(dashboardReportesProvider, (_, __) {});
    addTearDown(sub.close);

    await expectLater(
      container.read(dashboardReportesProvider.future),
      throwsA(isA<Exception>()),
    );
  });
}
