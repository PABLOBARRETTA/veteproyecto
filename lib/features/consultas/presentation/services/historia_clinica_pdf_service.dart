import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/calcular_estado_dosis_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';

/// Servicio de exportación de la historia clínica a PDF (REQ-025).
///
/// Arma un documento imprimible con cabecera de clínica, datos de la
/// mascota y su propietario, y el historial de atenciones recibido.
///
/// [buildPdf] es Dart puro (paquete `pdf`): no usa platform channels y es
/// directamente testeable. El paso de compartir/guardar queda en
/// [shareOrPrint], que delega en `printing` y solo se invoca desde la UI.
class HistoriaClinicaPdfService {
  /// Nombre de la clínica para la cabecera del documento.
  static const String clinicName = 'Vete Proyecto';

  /// Reloj inyectable para tests deterministas (default: [DateTime.now]).
  final DateTime Function() now;

  /// Ventana de anticipación (días) para calcular el estado de dosis.
  final int diasAnticipacion;

  final CalcularEstadoDosisUseCase _calcularEstadoDosis;

  HistoriaClinicaPdfService({
    DateTime Function()? now,
    this.diasAnticipacion = 30,
    CalcularEstadoDosisUseCase calcularEstadoDosis =
        const CalcularEstadoDosisUseCase(),
  })  : now = now ?? DateTime.now,
        _calcularEstadoDosis = calcularEstadoDosis;

  /// Genera los bytes del PDF con la ficha e historia clínica.
  ///
  /// [eventos] es la lista de eventos visibles del timeline (ya filtrada
  /// por la UI); el servicio la ordena DESC por fecha como refuerzo.
  /// [compress] desactiva la compresión para inspección en tests.
  Future<Uint8List> buildPdf({
    required Mascota mascota,
    Propietario? propietario,
    required List<Consulta> eventos,
    bool compress = true,
  }) async {
    final eventosDesc = List<Consulta>.from(eventos)
      ..sort((a, b) => b.fechaConsulta.compareTo(a.fechaConsulta));

    final doc = pw.Document(compress: compress);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          _buildHeader(),
          pw.SizedBox(height: 16),
          _buildPacienteSection(mascota, propietario),
          pw.SizedBox(height: 12),
          _buildEventosSection(eventosDesc),
        ],
      ),
    );
    return doc.save();
  }

  /// Comparte/guarda el PDF generado vía el selector del sistema.
  Future<void> shareOrPrint(Uint8List bytes, {required String fileName}) {
    return Printing.sharePdf(bytes: bytes, filename: fileName);
  }

  String fileNameFor(Mascota mascota) {
    final fecha = DateFormat('yyyyMMdd').format(now());
    final nombre = mascota.nombre.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    return 'historia_clinica_${nombre}_$fecha.pdf';
  }

  /// Detalle clínico legible de un evento, sin layout (REQ-028).
  ///
  /// Puro y público para testear el contenido sin parsear el PDF: incluye
  /// los campos clínicos de v1 (vacuna, próxima dosis, desparasitación) y
  /// el estado de dosis calculado con [CalcularEstadoDosisUseCase].
  List<String> detalleEvento(Consulta consulta) {
    final fechaFmt = DateFormat('dd/MM/yyyy');

    final detalles = <String>[
      'Veterinario: ${consulta.veterinario}',
      if (consulta.sintomas != null && consulta.sintomas!.isNotEmpty)
        'Síntomas: ${consulta.sintomas}',
      if (consulta.diagnostico != null && consulta.diagnostico!.isNotEmpty)
        'Diagnóstico: ${consulta.diagnostico}',
      if (consulta.tratamiento != null && consulta.tratamiento!.isNotEmpty)
        'Tratamiento: ${consulta.tratamiento}',
      if (consulta.observaciones != null && consulta.observaciones!.isNotEmpty)
        'Observaciones: ${consulta.observaciones}',
      if (consulta.nombreVacuna != null && consulta.nombreVacuna!.isNotEmpty)
        'Vacuna: ${consulta.nombreVacuna}',
      if (consulta.loteVacuna != null && consulta.loteVacuna!.isNotEmpty)
        'Lote de vacuna: ${consulta.loteVacuna}',
      if (consulta.fechaVencimientoVacuna != null)
        'Próxima dosis: ${fechaFmt.format(consulta.fechaVencimientoVacuna!)}',
      if (consulta.tipoEvento == TipoEvento.vacunacion)
        'Estado de dosis: ${_estadoDosis(consulta).label}',
      if (consulta.protocoloAnestesia != null &&
          consulta.protocoloAnestesia!.isNotEmpty)
        'Protocolo de anestesia: ${consulta.protocoloAnestesia}',
      if (consulta.productoDesparasitante != null &&
          consulta.productoDesparasitante!.isNotEmpty)
        'Producto desparasitante: ${consulta.productoDesparasitante}',
      if (consulta.fechaVencimientoDesparasitacion != null)
        'Vencimiento de desparasitación: '
            '${fechaFmt.format(consulta.fechaVencimientoDesparasitacion!)}',
      if (consulta.proximaCita != null)
        'Próxima cita: ${fechaFmt.format(consulta.proximaCita!)}',
    ];

    return detalles;
  }

  EstadoDosis _estadoDosis(Consulta consulta) {
    return _calcularEstadoDosis(
      proximaDosis: consulta.fechaVencimientoVacuna,
      now: now(),
      diasAnticipacion: diasAnticipacion,
    );
  }

  pw.Widget _buildHeader() {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey600),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            clinicName,
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Historia Clínica — Generada el '
            '${DateFormat('dd/MM/yyyy HH:mm').format(now())}',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPacienteSection(Mascota mascota, Propietario? propietario) {
    final rows = <pw.Widget>[
      _dato('Paciente', mascota.nombre),
      _dato('Especie', mascota.especie.displayName),
      _dato('Sexo', mascota.sexo.displayName),
      if (mascota.raza != null && mascota.raza!.isNotEmpty)
        _dato('Raza', mascota.raza!),
      if (mascota.ageDescription != null)
        _dato('Edad', mascota.ageDescription!),
      if (mascota.peso != null) _dato('Peso', '${mascota.peso} kg'),
    ];

    if (propietario != null) {
      rows.add(_dato('Propietario', '${propietario.nombre} ${propietario.apellido}'));
      rows.add(_dato('Teléfono', propietario.telefono));
      if (propietario.email != null && propietario.email!.isNotEmpty) {
        rows.add(_dato('Email', propietario.email!));
      }
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Datos del paciente',
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue800,
          ),
        ),
        pw.SizedBox(height: 6),
        ...rows,
      ],
    );
  }

  pw.Widget _buildEventosSection(List<Consulta> eventos) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Atenciones (${eventos.length})',
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue800,
          ),
        ),
        pw.SizedBox(height: 6),
        if (eventos.isEmpty)
          pw.Text('Sin atenciones registradas.')
        else
          ...eventos.map(_buildEventoCard),
      ],
    );
  }

  pw.Widget _buildEventoCard(Consulta c) {
    final fecha = DateFormat('dd/MM/yyyy').format(c.fechaConsulta);
    final detalles = detalleEvento(c);

    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(bottom: 8),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                fecha,
                style: pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey700,
                ),
              ),
              pw.Text(
                '${c.tipoEvento.label} · ${c.estado.label}',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue800,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            c.motivo,
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          ...detalles.map(
            (d) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 2),
              child: pw.Text(d, style: const pw.TextStyle(fontSize: 10)),
            ),
          ),
        ],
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
            width: 90,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ),
          pw.Expanded(
            child: pw.Text(value, style: const pw.TextStyle(fontSize: 10)),
          ),
        ],
      ),
    );
  }
}
