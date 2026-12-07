import 'package:meta/meta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';

/// Punto de la serie mensual del dashboard (REQ-104/REQ-106).
@immutable
class PuntoSerieMensual {
  /// Primer día del mes calendario que representa el punto.
  final DateTime mes;

  /// Consultas contabilizadas en el mes.
  final int consultas;

  /// Pacientes nuevos registrados en el mes.
  final int pacientesNuevos;

  const PuntoSerieMensual({
    required this.mes,
    required this.consultas,
    required this.pacientesNuevos,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PuntoSerieMensual &&
        other.mes == mes &&
        other.consultas == consultas &&
        other.pacientesNuevos == pacientesNuevos;
  }

  @override
  int get hashCode => Object.hash(mes, consultas, pacientesNuevos);

  @override
  String toString() {
    return 'PuntoSerieMensual(mes: $mes, consultas: $consultas, '
        'pacientesNuevos: $pacientesNuevos)';
  }
}

/// Agregación de solo lectura que alimenta el dashboard de reportes (REQ-103).
@immutable
class ResumenDashboard {
  /// Período usado para calcular las métricas.
  final PeriodoReporte periodo;

  /// Pacientes activos al cierre del período (REQ-102).
  final int pacientesActivos;

  /// Pacientes nuevos dentro del período (REQ-102).
  final int pacientesNuevos;

  /// Consultas contabilizadas en el período.
  final int consultas;

  /// Consultas contabilizadas con `tipoEvento == vacunacion`.
  final int vacunasAplicadas;

  /// Turnos contabilizados por estado, con los 5 estados presentes (REQ-105).
  final Map<TurnoEstado, int> turnosPorEstado;

  /// Consultas contabilizadas por tipo de evento, con los 4 tipos presentes
  /// (REQ-107).
  final Map<TipoEvento, int> consultasPorTipo;

  /// Serie mensual continua, un punto por mes calendario del período
  /// (REQ-104/REQ-106).
  final List<PuntoSerieMensual> serieMensual;

  const ResumenDashboard({
    required this.periodo,
    required this.pacientesActivos,
    required this.pacientesNuevos,
    required this.consultas,
    required this.vacunasAplicadas,
    required this.turnosPorEstado,
    required this.consultasPorTipo,
    required this.serieMensual,
  });

  int get turnosAtendidos => turnosPorEstado[TurnoEstado.atendido] ?? 0;

  int get turnosCancelados => turnosPorEstado[TurnoEstado.cancelado] ?? 0;

  int get turnosAusentes => turnosPorEstado[TurnoEstado.ausente] ?? 0;

  /// `true` cuando el período no tiene actividad registrada (REQ-108).
  ///
  /// [pacientesActivos] puede ser mayor a cero sin que el período tenga
  /// actividad: refleja el estado al cierre, no movimientos del período.
  bool get sinActividad =>
      consultas == 0 &&
      pacientesNuevos == 0 &&
      vacunasAplicadas == 0 &&
      turnosPorEstado.values.every((v) => v == 0);
}
