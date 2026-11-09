import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';

abstract interface class IPropietariosRepository {
  Future<List<Propietario>> getAll();
  Future<List<Propietario>> getAllIncludingInactive();
  Future<Propietario?> getById(String id);
  Future<List<Propietario>> searchByNombre(String query);
  Future<Propietario> create(Propietario propietario);
  Future<Propietario> update(Propietario propietario);
  Future<bool> delete(String id);
  Future<bool> reactivate(String id);
  Future<int> count();
}