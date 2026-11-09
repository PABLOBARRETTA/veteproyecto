import 'package:hive/hive.dart';

import '../../data/models/veterinario_collection.dart';
import '../../domain/exceptions/turno_exceptions.dart';

/// DAO for Veterinarios persistence using Hive.
///
/// Opera sobre una caja tipada `Box<VeterinarioCollection>` (typeId 4, caja
/// 'veterinarios' en producción, ver ADR-3 de 04-design.md), siguiendo el
/// mismo patrón de inyección de `Box` por constructor que `TurnosDao`.
class VeterinariosDao {
  final Box<VeterinarioCollection> _box;

  VeterinariosDao(this._box);

  /// Crea un nuevo veterinario.
  Future<void> create(VeterinarioCollection veterinario) async {
    await _box.put(veterinario.id, veterinario);
  }

  /// Obtiene un veterinario por id. Devuelve null si no existe.
  VeterinarioCollection? getById(String id) {
    return _box.get(id);
  }

  /// Devuelve los veterinarios, filtrando los inactivos por defecto
  /// (`soloActivos = true`). Pasar `soloActivos: false` para incluirlos.
  List<VeterinarioCollection> getAll({bool soloActivos = true}) {
    final todos = _box.values.toList();
    if (!soloActivos) return todos;
    return todos.where((v) => v.activo).toList();
  }

  /// Actualiza un veterinario existente.
  Future<void> update(VeterinarioCollection veterinario) async {
    await _box.put(veterinario.id, veterinario);
  }

  /// Baja lógica: `activo=false`, `fechaBaja=now`. No borra el registro ni
  /// los turnos históricos asociados (04-design.md §7.2).
  Future<void> deactivate(String id) async {
    final veterinario = _box.get(id);
    if (veterinario == null) throw VeterinarioNotFoundException(id);

    final actualizado = VeterinarioCollection(
      id: veterinario.id,
      nombre: veterinario.nombre,
      especialidad: veterinario.especialidad,
      activo: false,
      fechaAlta: veterinario.fechaAlta,
      fechaBaja: DateTime.now(),
    );
    await _box.put(id, actualizado);
  }
}
