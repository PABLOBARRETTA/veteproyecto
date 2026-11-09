import '../entities/turno.dart';

/// Contrato de repositorio para operaciones sobre [Turno]
/// (04-design.md §7.1). Delega la persistencia real a [TurnosDao], esta
/// interfaz vive en la capa de dominio.
abstract class ITurnosRepository {
  /// Aplica verificación defensiva de solapamiento antes de escribir (04-design.md §8.5).
  Future<void> create(Turno turno);
  Future<Turno?> getById(String id);

  /// Consulta central para vistas de calendario (diario/semanal/mensual).
  Future<List<Turno>> getTurnosByRangoFecha(DateTime inicio, DateTime fin);

  /// Usado por el validador de solapamiento (todos los turnos del veterinario,
  /// sin filtrar por rango — el filtrado por estado/exclusión lo hace el caller).
  Future<List<Turno>> getTurnosByVeterinario(String veterinarioId);

  Future<List<Turno>> getTurnosByMascotaId(String mascotaId);

  /// Aplica verificación defensiva de solapamiento antes de escribir (04-design.md §8.5).
  Future<void> update(Turno turno);
}
