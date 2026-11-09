import '../entities/turno.dart';
import '../repositories/i_turnos_repository.dart';

/// Consulta turnos en un rango de fechas (vistas de calendario). REQ-008.
class GetTurnosByRangoFechaUseCase {
  final ITurnosRepository _turnosRepository;
  const GetTurnosByRangoFechaUseCase(this._turnosRepository);

  Future<List<Turno>> call(DateTime inicio, DateTime fin) {
    return _turnosRepository.getTurnosByRangoFecha(inicio, fin);
  }
}
