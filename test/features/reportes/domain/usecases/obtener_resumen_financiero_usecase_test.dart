import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/caja/domain/entities/estado_sesion_caja.dart';
import 'package:veteproyecto/features/caja/domain/entities/movimiento_caja.dart';
import 'package:veteproyecto/features/caja/domain/entities/sesion_caja.dart';
import 'package:veteproyecto/features/cobros/domain/entities/estado_orden_cobro.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';
import 'package:veteproyecto/features/reportes/domain/models/registro_orden_cobro.dart';
import 'package:veteproyecto/features/reportes/domain/repositories/i_reportes_financieros_repository.dart';
import 'package:veteproyecto/features/reportes/domain/usecases/obtener_resumen_financiero_usecase.dart';

class MockReportesFinancierosRepository extends Mock
    implements IReportesFinancierosRepository {}

MovimientoCaja _ingreso({
  required double monto,
  required DateTime fecha,
  MedioPago medioPago = MedioPago.efectivo,
}) {
  return MovimientoCaja.ingreso(
    sesionCajaId: 's1',
    usuarioId: 'u1',
    monto: monto,
    medioPago: medioPago,
    fecha: fecha,
  );
}

RegistroOrdenCobro _orden({
  required String usuarioId,
  required double total,
  required DateTime fechaCreacion,
  EstadoOrdenCobro estado = EstadoOrdenCobro.pagada,
}) {
  return RegistroOrdenCobro(
    usuarioId: usuarioId,
    estado: estado,
    total: total,
    fechaCreacion: fechaCreacion,
  );
}

SesionCaja _sesion({required double diferencia}) {
  return SesionCaja(
    usuarioAperturaId: 'u1',
    estado: EstadoSesionCaja.cerrada,
    saldoInicial: 0,
    diferencia: diferencia,
    fechaApertura: DateTime(2026, 11, 3),
    fechaCierre: DateTime(2026, 11, 3, 20),
  );
}

void main() {
  late MockReportesFinancierosRepository repository;
  late ObtenerResumenFinancieroUseCase useCase;

  final periodo = PeriodoReporte.personalizado(
    DateTime(2026, 11, 1),
    DateTime(2026, 11, 30),
  );

  setUpAll(() {
    registerFallbackValue(DateTime(2000, 1, 1));
  });

  setUp(() {
    repository = MockReportesFinancierosRepository();
    useCase = ObtenerResumenFinancieroUseCase(repository);

    when(() => repository.getMovimientosEnRango(any(), any()))
        .thenAnswer((_) async => const []);
    when(() => repository.getOrdenesEnRango(any(), any()))
        .thenAnswer((_) async => const []);
    when(() => repository.getSesionesCerradasEnRango(any(), any()))
        .thenAnswer((_) async => const []);
  });

  test('consolida ingresos, egresos y desglose por medio de pago', () async {
    when(() => repository.getMovimientosEnRango(any(), any())).thenAnswer(
      (_) async => [
        _ingreso(monto: 1000, fecha: DateTime(2026, 11, 5)),
        _ingreso(
          monto: 500,
          fecha: DateTime(2026, 11, 10),
          medioPago: MedioPago.tarjetaDebito,
        ),
        MovimientoCaja.egreso(
          sesionCajaId: 's1',
          usuarioId: 'u1',
          monto: 200,
          fecha: DateTime(2026, 11, 12),
        ),
        _ingreso(monto: 999, fecha: DateTime(2026, 12, 1)),
      ],
    );

    final resumen = await useCase(periodo);

    expect(resumen.ingresosTotales, 1500);
    expect(resumen.egresosTotales, 200);
    expect(resumen.balance, 1300);
    expect(resumen.ingresosPorMedioPago[MedioPago.efectivo], 1000);
    expect(resumen.ingresosPorMedioPago[MedioPago.tarjetaDebito], 500);
    expect(resumen.ingresosPorMedioPago[MedioPago.transferencia], 0);
    verify(() => repository.getMovimientosEnRango(any(), any())).called(1);
  });

  test('agrupa atenciones por profesional y excluye anuladas', () async {
    when(() => repository.getOrdenesEnRango(any(), any())).thenAnswer(
      (_) async => [
        _orden(
          usuarioId: 'u1',
          total: 1000,
          fechaCreacion: DateTime(2026, 11, 5),
        ),
        _orden(
          usuarioId: 'u1',
          total: 300,
          fechaCreacion: DateTime(2026, 11, 6),
          estado: EstadoOrdenCobro.pendiente,
        ),
        _orden(
          usuarioId: 'u2',
          total: 700,
          fechaCreacion: DateTime(2026, 11, 7),
        ),
        _orden(
          usuarioId: 'u2',
          total: 999,
          fechaCreacion: DateTime(2026, 11, 8),
          estado: EstadoOrdenCobro.anulada,
        ),
      ],
    );

    final resumen = await useCase(
      periodo,
      nombresProfesionales: const {'u1': 'Dra. Gómez', 'u2': 'Dr. Pérez'},
    );

    expect(resumen.atencionesPorProfesional, hasLength(2));
    final primero = resumen.atencionesPorProfesional.first;
    expect(primero.profesionalId, 'u1');
    expect(primero.nombre, 'Dra. Gómez');
    expect(primero.atenciones, 2);
    expect(primero.montoCobrado, 1000);

    final segundo = resumen.atencionesPorProfesional[1];
    expect(segundo.profesionalId, 'u2');
    expect(segundo.nombre, 'Dr. Pérez');
    expect(segundo.atenciones, 1);
    expect(segundo.montoCobrado, 700);
  });

  test('resume comprobantes por estado y montos', () async {
    when(() => repository.getOrdenesEnRango(any(), any())).thenAnswer(
      (_) async => [
        _orden(
          usuarioId: 'u1',
          total: 1000,
          fechaCreacion: DateTime(2026, 11, 5),
        ),
        _orden(
          usuarioId: 'u1',
          total: 700,
          fechaCreacion: DateTime(2026, 11, 6),
        ),
        _orden(
          usuarioId: 'u2',
          total: 300,
          fechaCreacion: DateTime(2026, 11, 7),
          estado: EstadoOrdenCobro.pendiente,
        ),
        _orden(
          usuarioId: 'u2',
          total: 999,
          fechaCreacion: DateTime(2026, 11, 8),
          estado: EstadoOrdenCobro.anulada,
        ),
      ],
    );

    final resumen = await useCase(periodo);
    final comprobantes = resumen.comprobantes;

    expect(comprobantes.total, 4);
    expect(comprobantes.pagadas, 2);
    expect(comprobantes.pendientes, 1);
    expect(comprobantes.anuladas, 1);
    expect(comprobantes.montoPagado, 1700);
    expect(comprobantes.montoPendiente, 300);
  });

  test('agrega sesiones cerradas y diferencia de arqueo', () async {
    when(() => repository.getSesionesCerradasEnRango(any(), any())).thenAnswer(
      (_) async => [
        _sesion(diferencia: 50),
        _sesion(diferencia: -20),
      ],
    );

    final resumen = await useCase(periodo);

    expect(resumen.sesionesCajaCerradas, 2);
    expect(resumen.diferenciaArqueo, 30);
  });

  test('sin datos marca sinActividad y listas vacías', () async {
    final resumen = await useCase(periodo);

    expect(resumen.sinActividad, isTrue);
    expect(resumen.sinMediosPago, isTrue);
    expect(resumen.sinAtenciones, isTrue);
    expect(resumen.periodo, periodo);
  });

  test('usa el id como etiqueta cuando no hay nombre resuelto', () async {
    when(() => repository.getOrdenesEnRango(any(), any())).thenAnswer(
      (_) async => [
        _orden(
          usuarioId: 'prof-123',
          total: 100,
          fechaCreacion: DateTime(2026, 11, 5),
        ),
        _orden(
          usuarioId: 'u2',
          total: 100,
          fechaCreacion: DateTime(2026, 11, 6),
          estado: EstadoOrdenCobro.pendiente,
        ),
      ],
    );

    final resumen = await useCase(periodo);
    final nombres = resumen.atencionesPorProfesional
        .map((atencion) => atencion.nombre)
        .toList();

    expect(nombres, contains('prof-123'));
    expect(nombres, contains('u2'));
  });
}
