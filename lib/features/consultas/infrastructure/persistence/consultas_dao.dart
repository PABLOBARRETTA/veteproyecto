import 'package:hive/hive.dart';

import '../../data/models/consulta_collection.dart';

/// DAO for Consultas persistence using Hive
///
/// Provides CRUD operations for ConsultaCollection with:
/// - Filtering by mascotaId (active consultas only)
/// - Soft delete (sets activa=false)
/// - Sorting by fechaConsulta DESC
class ConsultasDao {
  final Box<Map> _box;

  ConsultasDao(this._box);

  /// Create a new consulta
  Future<void> create(ConsultaCollection consulta) async {
    final map = consulta.toMap();
    await _box.put(consulta.id, map);
  }

  /// Get consulta by ID
  /// Returns null if not found
  ConsultaCollection? getById(String id) {
    final map = _box.get(id);
    if (map == null) return null;
    return ConsultaCollection.fromMap(Map<String, dynamic>.from(map));
  }

  /// Get all active consultas for a specific mascota
  /// Filters by activa==true and mascotaId
  /// Sorted by fechaConsulta DESC (most recent first)
  List<ConsultaCollection> getByMascotaId(String mascotaId) {
    return _box.values
        .map((e) => ConsultaCollection.fromMap(Map<String, dynamic>.from(e)))
        .where((c) => c.mascotaId == mascotaId && c.activa == true)
        .toList()
      ..sort((a, b) => b.fechaConsulta.compareTo(a.fechaConsulta)); // DESC
  }

  /// Update existing consulta
  Future<void> update(ConsultaCollection consulta) async {
    final map = consulta.toMap();
    await _box.put(consulta.id, map);
  }

  /// Soft delete: sets activa=false and fechaBaja=now
  Future<void> softDelete(String id) async {
    final consulta = getById(id);
    if (consulta == null) return;

    // Create updated instance with activa=false and fechaBaja=now
    final updated = ConsultaCollection(
      id: consulta.id,
      mascotaId: consulta.mascotaId,
      fechaConsulta: consulta.fechaConsulta,
      motivo: consulta.motivo,
      sintomas: consulta.sintomas,
      diagnostico: consulta.diagnostico,
      tratamiento: consulta.tratamiento,
      observaciones: consulta.observaciones,
      veterinario: consulta.veterinario,
      proximaCita: consulta.proximaCita,
      adjuntos: consulta.adjuntos,
      estado: consulta.estado,
      activa: false,
      fechaAlta: consulta.fechaAlta,
      fechaBaja: DateTime.now(),
      tipoEvento: consulta.tipoEvento,
      nombreVacuna: consulta.nombreVacuna,
      loteVacuna: consulta.loteVacuna,
      fechaVencimientoVacuna: consulta.fechaVencimientoVacuna,
      protocoloAnestesia: consulta.protocoloAnestesia,
      productoDesparasitante: consulta.productoDesparasitante,
      fechaVencimientoDesparasitacion: consulta.fechaVencimientoDesparasitacion,
    );

    await update(updated);
  }

  /// Get all active consultas
  /// Used by StorageMonitor to calculate storage size
  List<ConsultaCollection> getAllActivas() {
    return _box.values
        .map((e) => ConsultaCollection.fromMap(Map<String, dynamic>.from(e)))
        .where((c) => c.activa == true)
        .toList();
  }
}
