import '../entities/veterinario.dart';

/// Contrato de repositorio para operaciones sobre [Veterinario]
/// (04-design.md §7.2). Delega la persistencia real a [VeterinariosDao],
/// esta interfaz vive en la capa de dominio.
abstract class IVeterinariosRepository {
  Future<void> create(Veterinario veterinario);
  Future<Veterinario?> getById(String id);
  Future<List<Veterinario>> getAll({bool soloActivos = true});
  Future<void> update(Veterinario veterinario);

  /// Soft delete: activo=false, fechaBaja=now. No borra turnos históricos.
  Future<void> deactivate(String id);
}
