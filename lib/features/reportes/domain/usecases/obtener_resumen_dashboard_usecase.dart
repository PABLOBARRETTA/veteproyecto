import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/repositories/i_consultas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_dashboard.dart';
import 'package:veteproyecto/features/reportes/domain/usecases/obtener_serie_mensual_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';

/// Orquesta las lecturas del dashboard y calcula KPIs y distribuciones
/// (REQ-102/REQ-103).
///
/// Lee cada fuente una sola vez por render y delega el bucketing mensual en
/// [ObtenerSerieMensualUseCase]. Todas las métricas usan el período
/// semiabierto `[inicio, fin)`.
class ObtenerResumenDashboardUseCase {
  final IMascotasRepository _mascotasRepository;
  final ITurnosRepository _turnosRepository;
  final IConsultasRepository _consultasRepository;
  final ObtenerSerieMensualUseCase _serieMensual;

  const ObtenerResumenDashboardUseCase(
    this._mascotasRepository,
    this._turnosRepository,
    this._consultasRepository,
    this._serieMensual,
  );

  Future<ResumenDashboard> call(PeriodoReporte periodo) async {
    final mascotas = await _mascotasRepository.getAllIncludingInactive();

    final consultas = (await _consultasRepository.getByRangoFecha(
      periodo.inicio,
      periodo.fin,
    ))
        .where((c) => c.activa && periodo.contiene(c.fechaConsulta))
        .toList();

    final turnos = (await _turnosRepository.getTurnosByRangoFecha(
      periodo.inicio,
      periodo.fin,
    ))
        .where((t) => periodo.contiene(t.fechaHoraInicio))
        .toList();

    final pacientesActivos = mascotas.where((m) {
      final fechaBaja = m.fechaBaja;
      return m.fechaAlta.isBefore(periodo.fin) &&
          (fechaBaja == null || !fechaBaja.isBefore(periodo.fin));
    }).length;

    final pacientesNuevos = mascotas
        .where((m) => periodo.contiene(m.fechaAlta))
        .length;

    final vacunasAplicadas = consultas
        .where((c) => c.tipoEvento == TipoEvento.vacunacion)
        .length;

    final turnosPorEstado = {
      for (final estado in TurnoEstado.values) estado: 0,
    };
    for (final turno in turnos) {
      turnosPorEstado[turno.estado] = turnosPorEstado[turno.estado]! + 1;
    }

    final consultasPorTipo = {
      for (final tipo in TipoEvento.values) tipo: 0,
    };
    for (final consulta in consultas) {
      consultasPorTipo[consulta.tipoEvento] =
          consultasPorTipo[consulta.tipoEvento]! + 1;
    }

    final serie = _serieMensual(
      periodo: periodo,
      consultas: consultas,
      mascotas: mascotas,
    );

    return ResumenDashboard(
      periodo: periodo,
      pacientesActivos: pacientesActivos,
      pacientesNuevos: pacientesNuevos,
      consultas: consultas.length,
      vacunasAplicadas: vacunasAplicadas,
      turnosPorEstado: turnosPorEstado,
      consultasPorTipo: consultasPorTipo,
      serieMensual: serie,
    );
  }
}
