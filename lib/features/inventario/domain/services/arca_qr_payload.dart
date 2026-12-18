import 'dart:convert';

/// Genera el payload del QR de ARCA (RG 4291/2018).
/// El QR codifica una URL con JSON base64: https://www.afip.gob.ar/fe/qr/?p=BASE64
class ArcaQrPayload {
  static String url({
    required String cuitEmisor,
    required int puntoVenta,
    required int tipoComprobante,
    required int numeroComprobante,
    required DateTime fecha,
    required double importe,
    required String moneda,
    required double cotizacion,
    required int tipoDocReceptor,
    required String nroDocReceptor,
    required String cae,
  }) {
    final json = {
      'ver': 1,
      'fecha': _fecha(fecha),
      'cuit': int.tryParse(cuitEmisor.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
      'ptoVta': puntoVenta,
      'tipoCmp': tipoComprobante,
      'nroCmp': numeroComprobante,
      'importe': double.parse(importe.toStringAsFixed(2)),
      'moneda': moneda,
      'ctz': cotizacion,
      'tipoDocRec': tipoDocReceptor,
      'nroDocRec':
          int.tryParse(nroDocReceptor.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
      'tipoCodAut': 'E', // CAE
      'codAut': int.tryParse(cae.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
    };
    final b64 = base64Url.encode(utf8.encode(jsonEncode(json)));
    return 'https://www.afip.gob.ar/fe/qr/?p=$b64';
  }

  static String _fecha(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
