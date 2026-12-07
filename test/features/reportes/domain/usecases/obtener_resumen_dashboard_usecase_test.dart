import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/repositories/i_consultas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_dashboard.dart';
import 'package:veteproyecto/features/reportes/domain/usecases/obtener_resumen_dashboard_usecase.dart';
import 'package:veteproyecto/features/reportes/domain/usecases/obtener_serie_mensual_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';

class MockMascotasRepository extends Mock implements IMascotasRepository {}

class MockTurnosRepository extends Mock implements ITurnosRepository {}

class MockConsultasRepository extends Mock implements IConsultasRepository {}

Mascota _mascota({
  required String id,
  required DateTime fechaAlta,
  DateTime? fechaBaja,
}) {
  return Mascota(
    id: id,
    nombre: 'Rex',
    especie: Especie.perro,
    sexo: Sexo.macho,
    propietarioId: 'p1',
    fechaAlta: fechaAlta,
    fechaBaja: fechaBaja,
  );
}

Consulta _consulta({
  required String id,
  required DateTime fecha,
  bool activa = true,
  TipoEvento tipoEvento = TipoEvento.consultaGeneral,
}) {
  return Consulta(
    id: id,
    mascotaId: 'm1',
    fechaConsulta: fecha,
    motivo: 'Consulta general',
    veterinario: 'Dra. Gómez',
    adjuntos: const [],
    estado: ConsultaEstado.finalizada,
    activa: activa,
    fechaAlta: fecha,
    tipoEvento: tipoEvento,
  );
}

Turno _turno({
  required String id,
  required DateTime inicio,
  TurnoEstado estado = TurnoEstado.pendiente,
}) {
  return Turno(
    id: id,
    mascotaId: 'm1',
    veterinarioId: 'v1',
    fechaHoraInicio: inicio,
    fechaHoraFin: inicio.add(const Duration(minutes: 30)),
    estado: estado,
    motivo: 'Control anual',
    fechaAlta: inicio,
  );
}

void main() {
  late MockMascotasRepository mascotasRepository;
  late MockTurnosRepository turnosRepository;
  late MockConsultasRepository consultasRepository;
  late ObtenerResumenDashboardUseCase useCase;

  final periodo = PeriodoReporte.personalizado(
    DateTime(2026, 9, 1),
    DateTime(2026, 9, 30),
  );

  setUpAll(() {
    registerFallbackValue(DateTime(2026, 1, 1));
  });

  setUp(() {
    mascotasRepository = MockMascotasRepository();
    turnosRepository = MockTurnosRepository();
    consultasRepository = MockConsultasRepository();
    useCase = ObtenerResumenDashboardUseCase(
      mascotasRepository,
      turnosRepository,
      consultasRepository,
      const ObtenerSerieMensualUseCase(),
    );
  });

  void stubSources({
    List<Mascota> mascotas = const [],
    List<Consulta> consultas = const [],
    List<Turno> turnos = const [],
  }) {
    when(() => mascotasRepository.getAllIncludingInactive())
        .thenAnswer((_) async => mascotas);
    when(() => consultasRepository.getByRangoFecha(any(), any()))
        .thenAnswer((_) async => consultas);
    when(() => turnosRepository.getTurnosByRangoFecha(any(), any()))
        .thenAnswer((_) async => turnos);
  }

  group('ObtenerResumenDashboardUseCase — KPIs de pacientes (REQ-102/103)', () {
    test('calcula activos al cierre y nuevos con bordes semiabiertos', () async {
      stubSources(mascotas: [
        _mascota(id: 'm1', fechaAlta: DateTime(2026, 8, 1)),
        _mascota(id: 'm2', fechaAlta: DateTime(2026, 9, 10)),
        _mascota(
          id: 'm3',
          fechaAlta: DateTime(2026, 9, 1),
          fechaBaja: DateTime(2026, 9, 5),
        ),
        _mascota(id: 'm4', fechaAlta: DateTime(2026, 10, 1)),
        _mascota(
          id: 'm5',
          fechaAlta: DateTime(2026, 8, 1),
          fechaBaja: DateTime(2026, 10, 1),
        ),
        _mascota(
          id: 'm6',
          fechaAlta: DateTime(2026, 8, 1),
          fechaBaja: DateTime(2026, 9, 30, 23),
        ),
      ]);

      final resumen = await useCase(periodo);

      expect(resumen.pacientesActivos, 3);
      expect(resumen.pacientesNuevos, 2);
    });
  });

  group('ObtenerResumenDashboardUseCase — consultas (REQ-102/103)', () {
    test('cuenta solo consultas activas dentro del período', () async {
      stubSources(consultas: [
        _consulta(
          id: 'c1',
          fecha: DateTime(2026, 9, 1),
          tipoEvento: TipoEvento.vacunacion,
        ),
        _consulta(
          id: 'c2',
          fecha: DateTime(2026, 9, 15),
          tipoEvento: TipoEvento.cirugia,
        ),
        _consulta(
          id: 'c3',
          fecha: DateTime(2026, 9, 30, 23, 59),
          tipoEvento: TipoEvento.vacunacion,
        ),
        _consulta(id: 'c4', fecha: DateTime(2026, 10, 1)),
        _consulta(
          id: 'c5',
          fecha: DateTime(2026, 9, 20),
          activa: false,
          tipoEvento: TipoEvento.vacunacion,
        ),
      ]);

      final resumen = await useCase(periodo);

      expect(resumen.consultas, 3);
      expect(resumen.vacunasAplicadas, 2);
      expect(resumen.consultasPorTipo, {
        TipoEvento.consultaGeneral: 0,
        TipoEvento.vacunacion: 2,
        TipoEvento.cirugia: 1,
        TipoEvento.desparasitacion: 0,
      });
      expect(resumen.serieMensual.single.consultas, 3);
    });
  });

  group('ObtenerResumenDashboardUseCase — turnos (REQ-102/105)', () {
    test('asigna por fechaHoraInicio y cuenta los cinco estados', () async {
      stubSources(turnos: [
        _turno(
          id: 't1',
          inicio: DateTime(2026, 8, 31, 23, 30),
          estado: TurnoEstado.atendido,
        ),
        _turno(
          id: 't2',
          inicio: DateTime(2026, 9, 1),
          estado: TurnoEstado.confirmado,
        ),
        _turno(
          id: 't3',
          inicio: DateTime(2026, 9, 15, 10),
          estado: TurnoEstado.atendido,
        ),
        _turno(
          id: 't4',
          inicio: DateTime(2026, 9, 20, 10),
          estado: TurnoEstado.cancelado,
        ),
        _turno(
          id: 't5',
          inicio: DateTime(2026, 9, 25, 10),
          estado: TurnoEstado.ausente,
        ),
        _turno(
          id: 't6',
          inicio: DateTime(2026, 10, 1),
          estado: TurnoEstado.atendido,
        ),
      ]);

      final resumen = await useCase(periodo);

      expect(resumen.turnosPorEstado, {
        TurnoEstado.pendiente: 0,
        TurnoEstado.confirmado: 1,
        TurnoEstado.cancelado: 1,
        TurnoEstado.atendido: 1,
        TurnoEstado.ausente: 1,
      });
      expect(resumen.turnosAtendidos, 1);
      expect(resumen.turnosCancelados, 1);
      expect(resumen.turnosAusentes, 1);
    });
  });

  group('ObtenerResumenDashboardUseCase — estado vacío (REQ-108)', () {
    test('sin actividad del período, sinActividad es true', () async {
      stubSources(mascotas: [
        _mascota(id: 'm1', fechaAlta: DateTime(2026, 8, 1)),
      ]);

      final resumen = await useCase(periodo);

      expect(resumen.sinActividad, isTrue);
      expect(resumen.pacientesActivos, 1);
      expect(resumen.consultas, 0);
      expect(resumen.pacientesNuevos, 0);
      expect(resumen.vacunasAplicadas, 0);
      expect(resumen.serieMensual, [
        PuntoSerieMensual(
          mes: DateTime(2026, 9, 1),
          consultas: 0,
          pacientesNuevos: 0,
        ),
      ]);
    });
  });

  group('ObtenerResumenDashboardUseCase — lectura única', () {
    test('lee cada fuente una sola vez y conserva el período', () async {
      stubSources();

      final resumen = await useCase(periodo);

      expect(resumen.periodo, periodo);
      verify(() => mascotasRepository.getAllIncludingInactive()).called(1);
      verify(
        () => consultasRepository.getByRangoFecha(
          periodo.inicio,
          periodo.fin,
        ),
      ).called(1);
      verify(
        () => turnosRepository.getTurnosByRangoFecha(
          periodo.inicio,
          periodo.fin,
        ),
      ).called(1);
    });
  });
}
