import 'package:hive_flutter/hive_flutter.dart';
import 'package:veteproyecto/features/mascotas/data/models/mascotas_table.dart';

class MascotasDao {
  static const String _boxName = 'mascotas';

  Box get _box => Hive.box(_boxName);

  Future<MascotaCollection> insertMascota(MascotaCollection mascota) async {
    await _box.put(mascota.id, mascota.toMap());
    return mascota;
  }

  Future<MascotaCollection?> getMascotaById(String id) async {
    final data = _box.get(id);
    if (data == null) return null;
    return MascotaCollection.fromMap(data);
  }

  Future<List<MascotaCollection>> getAllActiveMascotas() async {
    return _box.values
        .map((e) => MascotaCollection.fromMap(e))
        .where((m) => m.estado)
        .toList()
      ..sort((a, b) => a.nombre.compareTo(b.nombre));
  }
  
  /// Devuelve todas las mascotas (activas e inactivas) ordenadas por nombre.
  ///
  /// Usado por el listado cuando se habilita el toggle de inactivas
  /// (REQ-007 / REQ-008).
  Future<List<MascotaCollection>> getAllMascotas() async {
    return _box.values
        .map((e) => MascotaCollection.fromMap(e))
        .toList()
      ..sort(
        (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()),
      );
  }

  /// Alias for getAllActiveMascotas() - used by StorageMonitor
  Future<List<MascotaCollection>> getAllActivas() async {
    return getAllActiveMascotas();
  }

  Future<List<MascotaCollection>> getMascotasByPropietario(String propietarioId) async {
    return _box.values
        .map((e) => MascotaCollection.fromMap(e))
        .where((m) => m.propietarioId == propietarioId && m.estado)
        .toList();
  }

  Future<bool> softDeleteMascota(String id) async {
    final mascota = await getMascotaById(id);
    if (mascota == null) return false;
    mascota.estado = false;
    mascota.fechaBaja = DateTime.now();
    await _box.put(id, mascota.toMap());
    return true;
  }

  /// Reactiva una mascota dada de baja (REQ-009).
  ///
  /// Deja `estado = true` y limpia `fechaBaja`.
  Future<bool> reactivateMascota(String id) async {
    final mascota = await getMascotaById(id);
    if (mascota == null) return false;
    mascota.estado = true;
    mascota.fechaBaja = null;
    await _box.put(id, mascota.toMap());
    return true;
  }

  Future<int> countActiveMascotas() async {
    return _box.values
        .map((e) => MascotaCollection.fromMap(e))
        .where((m) => m.estado)
        .length;
  }

  /// Get all mascotas (including inactive) for a specific propietario
  /// 
  /// Unlike [getMascotasByPropietario], this method returns ALL mascotas
  /// (active and inactive) for the given propietarioId.
  /// Used in PropietarioDetailPage to show complete pet history.
  Future<List<MascotaCollection>> getMascotasByPropietarioId(
    String propietarioId,
  ) async {
    return _box.values
        .map((e) => MascotaCollection.fromMap(e))
        .where((m) => m.propietarioId == propietarioId)
        .toList();
  }
}