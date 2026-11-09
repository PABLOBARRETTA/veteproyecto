import '../../data/models/veterinario_collection.dart';
import '../../domain/entities/veterinario.dart';
import '../../domain/repositories/i_veterinarios_repository.dart';
import '../persistence/veterinarios_dao.dart';

/// Implementación de [IVeterinariosRepository] que delega en [VeterinariosDao]
/// y mapea entity↔collection (patrón de `ConsultasRepositoryImpl`, sin
/// validaciones adicionales de FK/storage: 04-design.md §7.2 no las pide).
class VeterinariosRepositoryImpl implements IVeterinariosRepository {
  final VeterinariosDao _dao;

  VeterinariosRepositoryImpl(this._dao);

  @override
  Future<void> create(Veterinario veterinario) async {
    final collection = VeterinarioCollection.fromEntity(veterinario);
    await _dao.create(collection);
  }

  @override
  Future<Veterinario?> getById(String id) async {
    final collection = _dao.getById(id);
    return collection?.toEntity();
  }

  @override
  Future<List<Veterinario>> getAll({bool soloActivos = true}) async {
    final collections = _dao.getAll(soloActivos: soloActivos);
    return collections.map((c) => c.toEntity()).toList();
  }

  @override
  Future<void> update(Veterinario veterinario) async {
    final collection = VeterinarioCollection.fromEntity(veterinario);
    await _dao.update(collection);
  }

  @override
  Future<void> deactivate(String id) async {
    await _dao.deactivate(id);
  }
}
