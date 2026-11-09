import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';

abstract interface class IMascotasRepository {
  Future<List<Mascota>> getAll();
  Future<List<Mascota>> getAllIncludingInactive();
  Future<Mascota?> getById(String id);
  Future<List<Mascota>> getByPropietario(String propietarioId);
  Future<List<Mascota>> getByPropietarioId(String propietarioId);
  Future<List<Mascota>> searchByNombre(String query);
  Future<List<Mascota>> filterByEspecie(Especie especie);
  Future<Mascota> create(Mascota mascota);
  Future<Mascota> update(Mascota mascota);
  Future<bool> delete(String id);
  Future<bool> reactivate(String id);
  Future<int> count();
}