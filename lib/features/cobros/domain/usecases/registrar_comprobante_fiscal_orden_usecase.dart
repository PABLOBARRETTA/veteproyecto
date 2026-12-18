import '../entities/orden_de_cobro.dart';
import '../exceptions/cobro_exceptions.dart';
import '../repositories/i_ordenes_cobro_repository.dart';

/// Registra los datos fiscales del comprobante ARCA emitido para una orden de
/// cobro, de modo que el recibo pueda reimprimirse con CAE, vencimiento,
/// punto de venta y número.
///
/// Se invoca inmediatamente después de obtener el CAE, para que la orden quede
/// con la información fiscal persistida en la tabla `ordenes_cobro`.
class RegistrarComprobanteFiscalOrdenUseCase {
  const RegistrarComprobanteFiscalOrdenUseCase(this._ordenes);

  final IOrdenesCobroRepository _ordenes;

  Future<OrdenDeCobro> call({
    required String ordenId,
    required String cae,
    required DateTime caeVencimiento,
    required int puntoVenta,
    required int numeroComprobante,
  }) async {
    final idNormalizado = ordenId.trim();
    if (idNormalizado.isEmpty) {
      throw const CobroValidationException(
        'La orden de cobro es obligatoria',
        field: 'ordenId',
      );
    }

    final caeNormalizado = cae.trim();
    if (caeNormalizado.isEmpty) {
      throw const CobroValidationException(
        'El CAE del comprobante es obligatorio',
        field: 'cae',
      );
    }

    if (puntoVenta <= 0) {
      throw const CobroValidationException(
        'El punto de venta debe ser mayor a cero',
        field: 'puntoVenta',
      );
    }

    if (numeroComprobante <= 0) {
      throw const CobroValidationException(
        'El número de comprobante debe ser mayor a cero',
        field: 'numeroComprobante',
      );
    }

    return _ordenes.registrarComprobanteFiscal(
      ordenId: idNormalizado,
      cae: caeNormalizado,
      caeVencimiento: caeVencimiento,
      puntoVenta: puntoVenta,
      numeroComprobante: numeroComprobante,
    );
  }
}
