import '../entities/orden_de_cobro.dart';

/// Contrato de persistencia para las órdenes de cobro y sus conceptos.
abstract class IOrdenesCobroRepository {
  Future<OrdenDeCobro> crear(OrdenDeCobro orden);

  Future<OrdenDeCobro> actualizar(OrdenDeCobro orden);

  Future<OrdenDeCobro?> getById(String id);

  Future<List<OrdenDeCobro>> getByPropietario(String propietarioId);

  Future<List<OrdenDeCobro>> getByConsulta(String consultaId);

  Future<List<OrdenDeCobro>> getByTurno(String turnoId);

  Future<List<OrdenDeCobro>> getRecientes({int limite = 50});

  /// Guarda los datos fiscales del comprobante ARCA emitido para una orden.
  Future<OrdenDeCobro> registrarComprobanteFiscal({
    required String ordenId,
    required String cae,
    required DateTime caeVencimiento,
    required int puntoVenta,
    required int numeroComprobante,
  });
}
