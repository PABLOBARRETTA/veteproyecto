import 'package:hive_flutter/hive_flutter.dart';
import 'package:veteproyecto/features/mascotas/data/models/propietarios_table.dart';

class PropietariosDao {
  static const String _boxName = 'propietarios';

  Box get _box => Hive.box(_boxName);

  Future<PropietarioCollection> insertPropietario(PropietarioCollection propietario) async {
    await _box.put(propietario.id, propietario.toMap());
    return propietario;
  }

  Future<PropietarioCollection?> getPropietarioById(String id) async {
    final data = _box.get(id);
    if (data == null) return null;
    return PropietarioCollection.fromMap(data);
  }

  Future<List<PropietarioCollection>> getAllActivePropietarios() async {
    return _box.values
        .map((e) => PropietarioCollection.fromMap(e))
        .where((p) => p.estado)
        .toList()
      ..sort((a, b) => a.nombre.compareTo(b.nombre));
  }

  /// Devuelve todos los propietarios (activos e inactivos) ordenados por nombre.
  ///
  /// Usado por el listado cuando se habilita el toggle de inactivos.
  Future<List<PropietarioCollection>> getAllPropietarios() async {
    return _box.values
        .map((e) => PropietarioCollection.fromMap(e))
        .toList()
      ..sort(
        (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()),
      );
  }

  Future<bool> softDeletePropietario(String id) async {
    final propietario = await getPropietarioById(id);
    if (propietario == null) return false;
    propietario.estado = false;
    propietario.fechaBaja = DateTime.now();
    await _box.put(id, propietario.toMap());
    return true;
  }

  /// Reactiva un propietario dado de baja.
  ///
  /// Deja `estado = true` y limpia `fechaBaja`.
  Future<bool> reactivatePropietario(String id) async {
    final propietario = await getPropietarioById(id);
    if (propietario == null) return false;
    propietario.estado = true;
    propietario.fechaBaja = null;
    await _box.put(id, propietario.toMap());
    return true;
  }

  Future<int> countActivePropietarios() async {
    return _box.values
        .map((e) => PropietarioCollection.fromMap(e))
        .where((p) => p.estado)
        .length;
  }
}