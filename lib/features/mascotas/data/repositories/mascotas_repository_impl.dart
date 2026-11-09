import 'package:veteproyecto/features/mascotas/data/datasources/mascotas_dao.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/data/models/mascotas_table.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';

class MascotasRepositoryImpl implements IMascotasRepository {
  final MascotasDao _dao;

  MascotasRepositoryImpl(this._dao);

  @override
  Future<List<Mascota>> getAll() async {
    final list = await _dao.getAllActiveMascotas();
    return list.map(_toEntity).toList();
  }

  @override
  Future<List<Mascota>> getAllIncludingInactive() async {
    final list = await _dao.getAllMascotas();
    return list.map(_toEntity).toList();
  }

  @override
  Future<Mascota?> getById(String id) async {
    final item = await _dao.getMascotaById(id);
    return item != null ? _toEntity(item) : null;
  }

  @override
  Future<List<Mascota>> getByPropietario(String propietarioId) async {
    final list = await _dao.getMascotasByPropietario(propietarioId);
    return list.map(_toEntity).toList();
  }

  @override
  Future<List<Mascota>> getByPropietarioId(String propietarioId) async {
    final list = await _dao.getMascotasByPropietarioId(propietarioId);
    return list.map(_toEntity).toList();
  }

  @override
  Future<List<Mascota>> searchByNombre(String query) async {
    final list = await _dao.getAllActiveMascotas();
    return list
        .where((m) => m.nombre.toLowerCase().contains(query.toLowerCase()))
        .map(_toEntity)
        .toList();
  }

  @override
  Future<List<Mascota>> filterByEspecie(Especie especie) async {
    final list = await _dao.getAllActiveMascotas();
    return list
        .where((m) => m.especie == especie)
        .map(_toEntity)
        .toList();
  }

  @override
  Future<Mascota> create(Mascota mascota) async {
    final collection = _toCollection(mascota);
    await _dao.insertMascota(collection);
    return mascota;
  }

  @override
  Future<Mascota> update(Mascota mascota) async {
    final collection = _toCollection(mascota);
    await _dao.insertMascota(collection);
    return mascota;
  }

  @override
  Future<bool> delete(String id) => _dao.softDeleteMascota(id);

  @override
  Future<bool> reactivate(String id) => _dao.reactivateMascota(id);

  @override
  Future<int> count() => _dao.countActiveMascotas();

  Mascota _toEntity(MascotaCollection m) => Mascota(
        id: m.id,
        nombre: m.nombre,
        especie: m.especie,
        raza: m.raza,
        sexo: m.sexo,
        fechaNacimiento: m.fechaNacimiento,
        peso: m.peso,
        foto: m.foto,
        propietarioId: m.propietarioId,
        estado: m.estado,
        fechaAlta: m.fechaAlta,
        fechaBaja: m.fechaBaja,
      );

  MascotaCollection _toCollection(Mascota m) => MascotaCollection(
        id: m.id,
        nombre: m.nombre,
        especie: m.especie,
        raza: m.raza,
        sexo: m.sexo,
        fechaNacimiento: m.fechaNacimiento,
        peso: m.peso,
        foto: m.foto,
        propietarioId: m.propietarioId,
        estado: m.estado,
        fechaAlta: m.fechaAlta,
        fechaBaja: m.fechaBaja,
      );
}