import 'package:veteproyecto/features/mascotas/data/datasources/propietarios_dao.dart';
import 'package:veteproyecto/features/mascotas/data/models/propietarios_table.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';

class PropietariosRepositoryImpl implements IPropietariosRepository {
  final PropietariosDao _dao;

  PropietariosRepositoryImpl(this._dao);

  @override
  Future<List<Propietario>> getAll() async {
    final list = await _dao.getAllActivePropietarios();
    return list.map(_toEntity).toList();
  }

  @override
  Future<List<Propietario>> getAllIncludingInactive() async {
    final list = await _dao.getAllPropietarios();
    return list.map(_toEntity).toList();
  }

  @override
  Future<Propietario?> getById(String id) async {
    final item = await _dao.getPropietarioById(id);
    return item != null ? _toEntity(item) : null;
  }

  @override
  Future<List<Propietario>> searchByNombre(String query) async {
    final list = await _dao.getAllActivePropietarios();
    return list
        .where((p) =>
            p.nombre.toLowerCase().contains(query.toLowerCase()) ||
            p.apellido.toLowerCase().contains(query.toLowerCase()))
        .map(_toEntity)
        .toList();
  }

  @override
  Future<Propietario> create(Propietario propietario) async {
    await _dao.insertPropietario(_toCollection(propietario));
    return propietario;
  }

  @override
  Future<Propietario> update(Propietario propietario) async {
    await _dao.insertPropietario(_toCollection(propietario));
    return propietario;
  }

  @override
  Future<bool> delete(String id) => _dao.softDeletePropietario(id);

  @override
  Future<bool> reactivate(String id) => _dao.reactivatePropietario(id);

  @override
  Future<int> count() => _dao.countActivePropietarios();

  Propietario _toEntity(PropietarioCollection p) => Propietario(
        id: p.id,
        nombre: p.nombre,
        apellido: p.apellido,
        telefono: p.telefono,
        email: p.email,
        dni: p.dni,
        direccion: p.direccion,
        estado: p.estado,
        fechaAlta: p.fechaAlta,
        fechaBaja: p.fechaBaja,
      );

  PropietarioCollection _toCollection(Propietario p) => PropietarioCollection(
        id: p.id,
        nombre: p.nombre,
        apellido: p.apellido,
        telefono: p.telefono,
        email: p.email,
        dni: p.dni,
        direccion: p.direccion,
        estado: p.estado,
        fechaAlta: p.fechaAlta,
        fechaBaja: p.fechaBaja,
      );
}