import '../entities/factura_arca.dart';
import 'package:veteproyecto/core/config/arca_config.dart';

/// Contrato de comunicación con ARCA.
///
/// IMPORTANTE (seguridad): WSAA requiere firmar un TRA con certificado X.509
/// (clave privada). Eso NO debe hacerse en el cliente Flutter; debe hacerlo un
/// backend/proxy seguro. Esta interfaz define ese contrato.
abstract class IArcaComprobanteService {
  ArcaConfig get config;

  /// Solicita CAE para un comprobante ya armado.
  /// El backend debe: obtener/renovar token+sign WSAA, llamar FECAESolicitar
  /// (WSFEv1) y devolver el CAE + vencimiento + número.
  Future<CaeResultado> solicitarCae(ComprobanteFiscalDraft draft);

  /// Consulta último comprobante autorizado (útil para secuencia / diagnóstico).
  Future<int> consultarUltimoAutorizado({
    required int puntoVenta,
    required TipoComprobanteArca tipo,
  });
}

class ArcaNoConfiguradaException implements Exception {
  final String message;
  const ArcaNoConfiguradaException([
    this.message =
        'Facturación ARCA no configurada. Definí ARCA_CUIT_EMISOR, ARCA_PUNTO_VENTA y ARCA_BACKEND_URL.',
  ]);
  @override
  String toString() => message;
}
