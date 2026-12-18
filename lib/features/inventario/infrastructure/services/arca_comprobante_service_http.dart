import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:veteproyecto/core/config/arca_config.dart';
import 'package:veteproyecto/features/inventario/domain/entities/factura_arca.dart';
import 'package:veteproyecto/features/inventario/domain/repositories/i_arca_comprobante_service.dart';

/// Implementación que delega en un backend propio.
///
/// El backend es responsable de:
/// - WSAA: generar TRA, firmarlo con certificado (PKCS#12) y obtener TA (token/sign)
/// - WSFEv1: FECompUltimoAutorizado + FECAESolicitar
/// - Resguardar la clave privada (NUNCA en la app)
///
/// Endpoints esperados (convención):
/// POST {base}/arca/wsfe/cae  -> body draft JSON, resp {cae, cae_vencimiento, numero, ...}
/// GET  {base}/arca/wsfe/ultimo?pto_vta=&tipo=
class ArcaComprobanteServiceHttp implements IArcaComprobanteService {
  ArcaComprobanteServiceHttp({required this.config, http.Client? client})
      : _client = client ?? http.Client();

  @override
  final ArcaConfig config;
  final http.Client _client;

  void _asegurarConfigurada() {
    if (!config.configurada) {
      throw const ArcaNoConfiguradaException();
    }
  }

  @override
  Future<CaeResultado> solicitarCae(ComprobanteFiscalDraft draft) async {
    _asegurarConfigurada();
    final uri = Uri.parse('${config.backendArcaBaseUrl}/arca/wsfe/cae');
    final resp = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'cuit_emisor': config.cuitEmisor,
        'ambiente': config.esHomologacion ? 'homologacion' : 'produccion',
        'draft': {
          'tipo_comprobante': draft.tipo.codigoAfip,
          'punto_venta': draft.puntoVenta,
          'tipo_documento': draft.tipoDocumentoReceptor.codigoAfip,
          'numero_documento': draft.numeroDocumentoReceptor,
          'condicion_iva_receptor': draft.condicionIvaReceptor.codigoAfip,
          'fecha_comprobante': _fechaAfip(draft.fechaComprobante),
          'importe_neto': draft.importeNeto,
          'importe_iva': draft.importeIva,
          'importe_total': draft.importeTotal,
          'concepto': draft.concepto,
          'moneda': draft.moneda,
          'cotizacion': draft.cotizacion,
          'alicuotas': draft.alicuotas.map((a) => a.toWsfeJson()).toList(),
          'observaciones': draft.observaciones,
        },
      }),
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Error ARCA backend (${resp.statusCode}): ${resp.body}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return CaeResultado(
      cae: data['cae']?.toString() ?? '',
      caeVencimiento:
          _parseFechaAfip(data['cae_vencimiento']?.toString() ?? ''),
      numeroComprobante: (data['numero'] as num?)?.toInt() ?? 0,
      tipo: draft.tipo,
      puntoVenta: draft.puntoVenta,
      observaciones: data['observaciones']?.toString(),
    );
  }

  @override
  Future<int> consultarUltimoAutorizado({
    required int puntoVenta,
    required TipoComprobanteArca tipo,
  }) async {
    _asegurarConfigurada();
    final uri = Uri.parse(
      '${config.backendArcaBaseUrl}/arca/wsfe/ultimo?pto_vta=$puntoVenta&tipo=${tipo.codigoAfip}',
    );
    final resp = await _client.get(uri);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Error ARCA backend (${resp.statusCode}): ${resp.body}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return (data['ultimo'] as num?)?.toInt() ?? 0;
  }

  static String _fechaAfip(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y$m$day';
  }

  static DateTime _parseFechaAfip(String v) {
    final s = v.replaceAll(RegExp(r'[^0-9]'), '');
    if (s.length == 8) {
      return DateTime(
        int.parse(s.substring(0, 4)),
        int.parse(s.substring(4, 6)),
        int.parse(s.substring(6, 8)),
      );
    }
    return DateTime.tryParse(v) ?? DateTime.now();
  }
}
