import '../entities/medicamento.dart';

abstract interface class IMedicamentosRepository {
  Future<List<Medicamento>> getAll();
  Future<List<Medicamento>> getAllActivos();
  Future<Medicamento?> getById(String id);
  Future<Medicamento?> getByCodigoBarras(String codigoBarras);
  Future<Medicamento> create(Medicamento medicamento);
  Future<Medicamento> update(Medicamento medicamento);
  Future<bool> darDeBaja(String id);
  Future<bool> reactivar(String id);
  Future<void> actualizarPrecios(Map<String, double> precios);
}
