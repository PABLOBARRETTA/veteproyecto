import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:veteproyecto/core/config/arca_config.dart';
import 'package:veteproyecto/features/inventario/domain/entities/factura_arca.dart';
import 'package:veteproyecto/features/inventario/domain/services/arca_qr_payload.dart';

class ComprobanteArcaDialog extends StatelessWidget {
  const ComprobanteArcaDialog({
    super.key,
    required this.draft,
    required this.resultado,
    required this.config,
    required this.lineas,
  });

  final ComprobanteFiscalDraft draft;
  final CaeResultado resultado;
  final ArcaConfig config;
  final List<({String nombre, int cantidad, double precio, double alicuota})>
      lineas;

  static final _fmt = NumberFormat.currency(locale: 'es_AR', symbol: r'$');
  static final _fmtFecha = DateFormat('dd/MM/yyyy');

  String get _qrUrl => ArcaQrPayload.url(
        cuitEmisor: config.cuitEmisor,
        puntoVenta: resultado.puntoVenta,
        tipoComprobante: resultado.tipo.codigoAfip,
        numeroComprobante: resultado.numeroComprobante,
        fecha: draft.fechaComprobante,
        importe: draft.importeTotal,
        moneda: draft.moneda,
        cotizacion: draft.cotizacion,
        tipoDocReceptor: draft.tipoDocumentoReceptor.codigoAfip,
        nroDocReceptor: draft.numeroDocumentoReceptor,
        cae: resultado.cae,
      );

  @override
  Widget build(BuildContext context) {
    final numero =
        '${resultado.puntoVenta.toString().padLeft(5, '0')}-${resultado.numeroComprobante.toString().padLeft(8, '0')}';
    return AlertDialog(
      title: Text('${resultado.tipo.label} $numero'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _row('Emisor', config.razonSocialEmisor),
              _row('CUIT emisor', config.cuitEmisor),
              _row('Condición IVA', config.condicionIvaEmisor),
              _row('Punto de venta',
                  resultado.puntoVenta.toString().padLeft(5, '0')),
              _row('Fecha', _fmtFecha.format(draft.fechaComprobante)),
              const Divider(),
              _row(
                  'Receptor',
                  draft.numeroDocumentoReceptor == '0'
                      ? 'Consumidor Final'
                      : draft.numeroDocumentoReceptor),
              _row('Doc. receptor',
                  '${draft.tipoDocumentoReceptor.label} ${draft.numeroDocumentoReceptor}'),
              _row('Cond. IVA receptor', draft.condicionIvaReceptor.label),
              const Divider(),
              const Text('Detalle',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              for (final l in lineas)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(child: Text('${l.cantidad} x ${l.nombre}')),
                      Text(_fmt.format(l.precio * l.cantidad)),
                    ],
                  ),
                ),
              const Divider(),
              _row('Neto gravado', _fmt.format(draft.importeNeto)),
              for (final a in draft.alicuotas)
                _row('IVA ${a.porcentaje.toStringAsFixed(2)}%',
                    _fmt.format(a.importe)),
              _row('TOTAL', _fmt.format(draft.importeTotal), bold: true),
              const Divider(),
              _row('CAE', resultado.cae),
              _row('Vto. CAE', _fmtFecha.format(resultado.caeVencimiento)),
              _row('Ambiente',
                  config.esHomologacion ? 'HOMOLOGACIÓN' : 'PRODUCCIÓN'),
              const SizedBox(height: 12),
              Center(
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(8),
                  child: QrImageView(
                    data: _qrUrl,
                    size: 160,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Center(
                child: Text('QR ARCA (RG 4291/2018)',
                    style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style =
        TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 160, child: Text(label, style: style)),
          Expanded(child: Text(value, style: style)),
        ],
      ),
    );
  }
}
