import 'package:meta/meta.dart';
import 'package:veteproyecto/core/config/arca_config.dart';
import 'package:veteproyecto/features/inventario/domain/entities/factura_arca.dart';

/// Comprobante fiscal emitido por ARCA y asociado a una venta.
///
/// Persiste los datos que la app necesita para reimprimir y auditar una
/// factura sin volver a consultar el web service: CAE, vencimiento del CAE,
/// punto de venta, número, tipo y montos.
@immutable
class ComprobanteFiscal {
  final String? id;
  final String ventaId;
  final TipoComprobanteArca tipo;
  final int puntoVenta;
  final int numero;
  final String cae;
  final DateTime caeVencimiento;
  final String cuitEmisor;
  final String condicionIvaEmisor;
  final double importeNeto;
  final double importeIva;
  final double importeTotal;
  final String? observaciones;
  final DateTime fechaEmision;

  const ComprobanteFiscal({
    this.id,
    required this.ventaId,
    required this.tipo,
    required this.puntoVenta,
    required this.numero,
    required this.cae,
    required this.caeVencimiento,
    required this.cuitEmisor,
    required this.condicionIvaEmisor,
    required this.importeNeto,
    required this.importeIva,
    required this.importeTotal,
    this.observaciones,
    required this.fechaEmision,
  });

  /// Arma el comprobante persistible a partir del borrador enviado a ARCA y
  /// el resultado autorizado (CAE).
  factory ComprobanteFiscal.desdeEmision({
    required String ventaId,
    required ComprobanteFiscalDraft draft,
    required CaeResultado resultado,
    required ArcaConfig config,
    String? observaciones,
  }) {
    return ComprobanteFiscal(
      ventaId: ventaId,
      tipo: draft.tipo,
      puntoVenta: resultado.puntoVenta,
      numero: resultado.numeroComprobante,
      cae: resultado.cae,
      caeVencimiento: resultado.caeVencimiento,
      cuitEmisor: config.cuitEmisor,
      condicionIvaEmisor: config.condicionIvaEmisor,
      importeNeto: draft.importeNeto,
      importeIva: draft.importeIva,
      importeTotal: draft.importeTotal,
      observaciones: observaciones ?? draft.observaciones,
      fechaEmision: draft.fechaComprobante,
    );
  }

  /// Número formateado estilo ARCA: `00003-00000042`.
  String get numeroFormateado =>
      '${puntoVenta.toString().padLeft(5, '0')}-'
      '${numero.toString().padLeft(8, '0')}';

  bool get caeVigente => !DateTime.now().isAfter(caeVencimiento);

  ComprobanteFiscal copyWith({String? id}) => ComprobanteFiscal(
        id: id ?? this.id,
        ventaId: ventaId,
        tipo: tipo,
        puntoVenta: puntoVenta,
        numero: numero,
        cae: cae,
        caeVencimiento: caeVencimiento,
        cuitEmisor: cuitEmisor,
        condicionIvaEmisor: condicionIvaEmisor,
        importeNeto: importeNeto,
        importeIva: importeIva,
        importeTotal: importeTotal,
        observaciones: observaciones,
        fechaEmision: fechaEmision,
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ComprobanteFiscal &&
        other.id == id &&
        other.ventaId == ventaId &&
        other.tipo == tipo &&
        other.puntoVenta == puntoVenta &&
        other.numero == numero &&
        other.cae == cae &&
        other.caeVencimiento == caeVencimiento &&
        other.cuitEmisor == cuitEmisor &&
        other.condicionIvaEmisor == condicionIvaEmisor &&
        other.importeNeto == importeNeto &&
        other.importeIva == importeIva &&
        other.importeTotal == importeTotal &&
        other.observaciones == observaciones &&
        other.fechaEmision == fechaEmision;
  }

  @override
  int get hashCode => Object.hash(
        id,
        ventaId,
        tipo,
        puntoVenta,
        numero,
        cae,
        caeVencimiento,
        cuitEmisor,
        condicionIvaEmisor,
        importeNeto,
        importeIva,
        importeTotal,
        observaciones,
        fechaEmision,
      );

  @override
  String toString() =>
      'ComprobanteFiscal(id: $id, ventaId: $ventaId, tipo: $tipo, '
      'numero: $numeroFormateado, cae: $cae, caeVto: $caeVencimiento)';
}
