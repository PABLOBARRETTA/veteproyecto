import '../entities/consulta.dart';

/// Repository contract for Consulta operations (Clean Architecture)
/// 
/// Defines domain-level operations for consulta management with:
/// - FK validation (mascotaId must exist)
/// - Storage limit enforcement (40MB max)
/// - Business logic isolation from infrastructure
abstract class IConsultasRepository {
  /// Create new consulta
  /// 
  /// Throws [Exception] if mascotaId does not exist (FK validation)
  /// Throws [Exception] if storage would exceed 40MB limit
  Future<void> create(Consulta consulta);
  
  /// Get consulta by ID
  /// 
  /// Returns null if not found
  Future<Consulta?> getById(String id);
  
  /// Get all active consultas for a mascota
  /// 
  /// Results sorted by fechaConsulta DESC (most recent first)
  /// Only returns active consultas (activa==true)
  Future<List<Consulta>> getByMascotaId(String mascotaId);
  
  Future<List<Consulta>> getAllActivas();

  /// Get all active consultas with `inicio <= fechaConsulta < fin`
  /// 
  /// Results sorted by fechaConsulta ASC (oldest first)
  /// Only returns active consultas (activa==true)
  Future<List<Consulta>> getByRangoFecha(DateTime inicio, DateTime fin);
  
  /// Update existing consulta
  /// 
  /// Throws [Exception] if mascotaId does not exist (FK validation if changed)
  /// Throws [Exception] if storage would exceed 40MB limit
  Future<void> update(Consulta consulta);
  
  /// Soft delete consulta
  /// 
  /// Sets activa=false and fechaBaja=now
  Future<void> delete(String id);
}
