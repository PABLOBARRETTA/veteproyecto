import 'package:veteproyecto/features/facturacion/domain/entities/comprobante_fiscal.dart';

abstract interface class IComprobantesRepository {
  /// Persiste el comprobante emitido y refleja CAE/número en la venta.
  Future<ComprobanteFiscal> registrar(ComprobanteFiscal comprobante);

  Future<ComprobanteFiscal?> getByVenta(String ventaId);

  Future<List<ComprobanteFiscal>> getRecientes({int limite = 50});
}
