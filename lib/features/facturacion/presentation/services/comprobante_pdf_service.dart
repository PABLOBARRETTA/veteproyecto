import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:veteproyecto/features/cobros/domain/entities/orden_cobro_item.dart';
import 'package:veteproyecto/features/cobros/domain/entities/orden_de_cobro.dart';
import 'package:veteproyecto/features/configuracion/domain/entities/clinica_config.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/comprobante_fiscal.dart';

/// Servicio de exportación a PDF de recibos de cobro y comprobantes.
///
/// Arma un documento imprimible con:
/// * Membrete de la clínica (logo descargado por HTTP + datos institucionales).
/// * Datos del comprobante (fecha, cliente, mascota, medio de pago, estado).
/// * Desglose de conceptos (honorarios, vacunas, medicamentos) y total.
/// * Bloque fiscal opcional con CAE/número cuando el recibo está asociado a un
///   [ComprobanteFiscal] emitido por ARCA.
///
/// [buildPdf] es Dart puro sobre el paquete `pdf`: no usa platform channels y
/// es directamente testeable. Compartir/imprimir queda en [shareOrPrint], que
/// delega en `printing` y solo se invoca desde la UI.
class ComprobantePdfService {
  /// Reloj inyectable para tests deterministas (default: [DateTime.now]).
  final DateTime Function() now;

  /// Datos institucionales que encabezan el documento.
  final ClinicaConfig clinicaConfig;

  /// Descargador de bytes del logo. Inyectable para tests; por defecto usa
  /// HTTP contra [ClinicaConfig.logoUrl].
  final Future<Uint8List> Function(String url)? _logoLoader;

  final NumberFormat _moneda;
  final DateFormat _fecha;
  final DateFormat _fechaHora;

  ComprobantePdfService({
    DateTime Function()? now,
    this.clinicaConfig = ClinicaConfig.porDefecto,
    Future<Uint8List> Function(String url)? logoLoader,
  })  : now = now ?? DateTime.now,
        _logoLoader = logoLoader,
        _moneda = NumberFormat.currency(locale: 'es_AR', symbol: r'$'),
        _fecha = DateFormat('dd/MM/yyyy'),
        _fechaHora = DateFormat('dd/MM/yyyy HH:mm');

  /// Genera los bytes del PDF del recibo/comprobante.
  ///
  /// [clienteNombre] y [mascotaNombre] son textos ya resueltos por la UI.
  /// [comprobanteFiscal] es opcional: si se pasa, se imprime el bloque fiscal
  /// con CAE, número y montos. [compress] desactiva la compresión para
  /// inspección en tests.
  Future<Uint8List> buildPdf({
    required OrdenDeCobro orden,
    String? clienteNombre,
    String? mascotaNombre,
    ComprobanteFiscal? comprobanteFiscal,
    bool compress = true,
  }) async {
    final logo = await _cargarLogo();
    final fiscal = _buildFiscalSection(orden, comprobanteFiscal);

    final doc = pw.Document(compress: compress);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          _buildHeader(logo),
          pw.SizedBox(height: 16),
          _buildDatosSection(orden, clienteNombre, mascotaNombre),
          pw.SizedBox(height: 16),
          _buildItemsSection(orden),
          pw.SizedBox(height: 12),
          _buildTotalesSection(orden),
          if (fiscal != null) ...[
            pw.SizedBox(height: 16),
            fiscal,
          ],
          if ((orden.observaciones ?? '').trim().isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _buildObservaciones(orden.observaciones!.trim()),
          ],
          pw.SizedBox(height: 16),
          _buildFooter(tieneComprobanteFiscal: fiscal != null),
        ],
      ),
    );
    return doc.save();
  }

  /// Comparte/guarda el PDF generado vía el selector del sistema.
  Future<void> shareOrPrint(Uint8List bytes, {required String fileName}) {
    return Printing.sharePdf(bytes: bytes, filename: fileName);
  }

  String fileNameFor(OrdenDeCobro orden) {
    final fecha = DateFormat('yyyyMMdd').format(
      orden.fechaPago ?? orden.fechaCreacion,
    );
    final id = (orden.id ?? '').replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    final sufijo = id.length >= 8 ? id.substring(0, 8) : id;
    return 'recibo_cobro_${sufijo.isEmpty ? 'borrador' : sufijo}_$fecha.pdf';
  }

  /// Descarga el logo de la clínica si [ClinicaConfig.logoUrl] está definido.
  ///
  /// Devuelve `null` ante cualquier fallo (URL vacía, red caída, status no
  /// exitoso o bytes no decodificables) para no romper la generación del PDF.
  Future<pw.MemoryImage?> _cargarLogo() async {
    final url = (clinicaConfig.logoUrl ?? '').trim();
    if (url.isEmpty) return null;
    try {
      final loader = _logoLoader ?? _descargarLogo;
      final bytes = await loader(url);
      if (bytes.isEmpty) return null;
      return pw.MemoryImage(bytes);
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List> _descargarLogo(String url) async {
    final respuesta = await http.get(Uri.parse(url));
    if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
      throw http.ClientException(
        'No se pudo descargar el logo (HTTP ${respuesta.statusCode})',
        Uri.parse(url),
      );
    }
    return respuesta.bodyBytes;
  }

  pw.Widget _buildHeader(pw.MemoryImage? logo) {
    final contacto = _lineaContacto();
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey600),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (logo != null) ...[
            pw.Container(
              width: 56,
              height: 56,
              margin: const pw.EdgeInsets.only(right: 12),
              child: pw.Image(logo, fit: pw.BoxFit.contain),
            ),
          ],
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  clinicaConfig.nombre,
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                if (contacto.isNotEmpty) ...[
                  pw.SizedBox(height: 2),
                  pw.Text(
                    contacto,
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
                pw.SizedBox(height: 4),
                pw.Text(
                  'Recibo de Cobro - Generado el '
                  '${_fechaHora.format(now())}',
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _lineaContacto() {
    final partes = <String>[
      if (clinicaConfig.telefono.trim().isNotEmpty)
        'Tel. ${clinicaConfig.telefono.trim()}',
      if ((clinicaConfig.direccion ?? '').trim().isNotEmpty)
        clinicaConfig.direccion!.trim(),
      if ((clinicaConfig.email ?? '').trim().isNotEmpty)
        clinicaConfig.email!.trim(),
      if ((clinicaConfig.cuit ?? '').trim().isNotEmpty)
        'CUIT ${clinicaConfig.cuit!.trim()}',
    ];
    return partes.join(' · ');
  }

  pw.Widget _buildDatosSection(
    OrdenDeCobro orden,
    String? clienteNombre,
    String? mascotaNombre,
  ) {
    final fecha = orden.fechaPago ?? orden.fechaCreacion;
    final filas = <pw.Widget>[
      _dato('Recibo N°', (orden.id ?? '').isEmpty ? 'Borrador' : orden.id!),
      _dato('Fecha', _fechaHora.format(fecha)),
      _dato('Cliente', _oGuion(clienteNombre)),
      _dato('Mascota', _oGuion(mascotaNombre)),
      _dato('Medio de pago', orden.medioPago?.label ?? 'No informado'),
      _dato('Estado', orden.estado.label),
    ];

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _tituloSeccion('Datos del comprobante'),
        pw.SizedBox(height: 6),
        ...filas,
      ],
    );
  }

  pw.Widget _buildItemsSection(OrdenDeCobro orden) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _tituloSeccion('Detalle de conceptos'),
        pw.SizedBox(height: 6),
        if (orden.items.isEmpty)
          pw.Text('Sin conceptos registrados.')
        else
          pw.Table(
            columnWidths: const {
              0: pw.FlexColumnWidth(2.2),
              1: pw.FlexColumnWidth(4.5),
              2: pw.FlexColumnWidth(1),
              3: pw.FlexColumnWidth(2),
              4: pw.FlexColumnWidth(2.2),
            },
            border: pw.TableBorder.all(
              color: PdfColors.grey400,
              width: 0.5,
            ),
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  _celda('Tipo', bold: true),
                  _celda('Descripción', bold: true),
                  _celda('Cant.', bold: true, alinearDerecha: true),
                  _celda('P. Unit.', bold: true, alinearDerecha: true),
                  _celda('Subtotal', bold: true, alinearDerecha: true),
                ],
              ),
              for (final item in orden.items) _filaItem(item),
            ],
          ),
      ],
    );
  }

  pw.TableRow _filaItem(OrdenCobroItem item) {
    return pw.TableRow(
      children: [
        _celda(item.tipo.label),
        _celda(item.descripcion),
        _celda('${item.cantidad}', alinearDerecha: true),
        _celda(_moneda.format(item.precioUnitario), alinearDerecha: true),
        _celda(_moneda.format(item.subtotal), alinearDerecha: true),
      ],
    );
  }

  pw.Widget _buildTotalesSection(OrdenDeCobro orden) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey600),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'TOTAL',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            _moneda.format(orden.total),
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  /// Arma el bloque fiscal a partir del [ComprobanteFiscal] explícito o, si no
  /// se pasó, de los datos fiscales persistidos en la propia [OrdenDeCobro].
  ///
  /// Devuelve `null` cuando no hay información fiscal disponible, de modo que el
  /// recibo se imprima como documento no fiscal.
  pw.Widget? _buildFiscalSection(
    OrdenDeCobro orden,
    ComprobanteFiscal? comprobante,
  ) {
    if (comprobante != null) return _fiscalDesdeComprobante(comprobante);
    if (!orden.tieneDatosFiscales) return null;
    return _fiscalDesdeOrden(orden);
  }

  pw.Widget _fiscalDesdeComprobante(ComprobanteFiscal comprobante) {
    return _contenedorFiscal(
      [
        _dato('Tipo', comprobante.tipo.label),
        _dato('Número', comprobante.numeroFormateado),
        _dato('CAE', comprobante.cae),
        _dato('Vto. CAE', _fecha.format(comprobante.caeVencimiento)),
        _dato('CUIT emisor', comprobante.cuitEmisor),
        _dato('Condición IVA', comprobante.condicionIvaEmisor),
        _dato('Importe neto', _moneda.format(comprobante.importeNeto)),
        _dato('IVA', _moneda.format(comprobante.importeIva)),
        _dato('Total', _moneda.format(comprobante.importeTotal)),
      ],
    );
  }

  pw.Widget _fiscalDesdeOrden(OrdenDeCobro orden) {
    final cuit = (clinicaConfig.cuit ?? '').trim();
    final vto = orden.caeVencimiento;
    return _contenedorFiscal(
      [
        _dato('Número', orden.numeroComprobanteFormateado ?? '—'),
        _dato('CAE', (orden.cae ?? '').trim()),
        _dato('Vto. CAE', vto == null ? '—' : _fecha.format(vto)),
        if (cuit.isNotEmpty) _dato('CUIT emisor', cuit),
        _dato('Total', _moneda.format(orden.total)),
      ],
    );
  }

  pw.Widget _contenedorFiscal(List<pw.Widget> filas) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.blue800),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Comprobante fiscal',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue800,
            ),
          ),
          pw.SizedBox(height: 6),
          ...filas,
        ],
      ),
    );
  }

  pw.Widget _buildObservaciones(String observaciones) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _tituloSeccion('Observaciones'),
        pw.SizedBox(height: 4),
        pw.Text(observaciones, style: const pw.TextStyle(fontSize: 10)),
      ],
    );
  }

  pw.Widget _buildFooter({required bool tieneComprobanteFiscal}) {
    final leyenda = tieneComprobanteFiscal
        ? 'Comprobante autorizado por ARCA. Verifique el CAE en '
            'www.afip.gob.ar/fe/qr.'
        : 'Documento no fiscal. Recibo interno de pago.';
    return pw.Container(
      width: double.infinity,
      child: pw.Text(
        leyenda,
        textAlign: pw.TextAlign.center,
        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
      ),
    );
  }

  pw.Widget _tituloSeccion(String texto) {
    return pw.Text(
      texto,
      style: pw.TextStyle(
        fontSize: 13,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.blue800,
      ),
    );
  }

  pw.Widget _dato(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 110,
            child: pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ),
          pw.Expanded(
            child: pw.Text(value, style: const pw.TextStyle(fontSize: 10)),
          ),
        ],
      ),
    );
  }

  pw.Widget _celda(
    String texto, {
    bool bold = false,
    bool alinearDerecha = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        texto,
        textAlign: alinearDerecha ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  String _oGuion(String? valor) {
    final normalizado = (valor ?? '').trim();
    return normalizado.isEmpty ? '—' : normalizado;
  }
}
