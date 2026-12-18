import 'package:meta/meta.dart';

enum TipoComprobanteArca {
  facturaA(1, 'Factura A'),
  facturaB(6, 'Factura B'),
  facturaC(11, 'Factura C'),
  consumidorFinal(11, 'Consumidor Final');

  const TipoComprobanteArca(this.codigoAfip, this.label);
  final int codigoAfip;
  final String label;
}

enum CondicionIvaReceptor {
  responsableInscripto(1, 'Responsable Inscripto'),
  monotributo(6, 'Monotributo'),
  exento(4, 'Exento'),
  consumidorFinal(5, 'Consumidor Final'),
  noCategorizado(7, 'No categorizado');

  const CondicionIvaReceptor(this.codigoAfip, this.label);
  final int codigoAfip;
  final String label;
}

enum TipoDocumentoArca {
  cuit(80, 'CUIT'),
  cuil(86, 'CUIL'),
  dni(96, 'DNI'),
  sinIdentificar(99, 'Sin identificar'),
  consumidorFinal(99, 'Consumidor Final');

  const TipoDocumentoArca(this.codigoAfip, this.label);
  final int codigoAfip;
  final String label;
}

@immutable
class AlicuotaIvaArca {
  final int idAfip; // 5=21%, 4=10.5%, 6=27%, 3=0%, etc.
  final double porcentaje;
  final double baseImponible;
  final double importe;

  const AlicuotaIvaArca({
    required this.idAfip,
    required this.porcentaje,
    required this.baseImponible,
    required this.importe,
  });

  static int idPorPorcentaje(double porcentaje) {
    if ((porcentaje - 21).abs() < 0.01) return 5;
    if ((porcentaje - 10.5).abs() < 0.01) return 4;
    if ((porcentaje - 27).abs() < 0.01) return 6;
    if ((porcentaje - 5).abs() < 0.01) return 8;
    if ((porcentaje - 2.5).abs() < 0.01) return 9;
    if (porcentaje.abs() < 0.01) return 3;
    return 5;
  }

  Map<String, dynamic> toWsfeJson() => {
        'Id': idAfip,
        'BaseImp': double.parse(baseImponible.toStringAsFixed(2)),
        'Importe': double.parse(importe.toStringAsFixed(2)),
      };
}

@immutable
class ComprobanteFiscalDraft {
  final TipoComprobanteArca tipo;
  final int puntoVenta;
  final TipoDocumentoArca tipoDocumentoReceptor;
  final String numeroDocumentoReceptor; // CUIT/DNI o 0
  final CondicionIvaReceptor condicionIvaReceptor;
  final DateTime fechaComprobante;
  final double importeNeto;
  final double importeIva;
  final double importeTotal;
  final List<AlicuotaIvaArca> alicuotas;
  final String concepto; // 1 productos, 2 servicios, 3 ambos
  final String moneda;
  final double cotizacion;
  final String? observaciones;

  const ComprobanteFiscalDraft({
    required this.tipo,
    required this.puntoVenta,
    required this.tipoDocumentoReceptor,
    required this.numeroDocumentoReceptor,
    required this.condicionIvaReceptor,
    required this.fechaComprobante,
    required this.importeNeto,
    required this.importeIva,
    required this.importeTotal,
    required this.alicuotas,
    this.concepto = '1',
    this.moneda = 'PES',
    this.cotizacion = 1,
    this.observaciones,
  });
}

@immutable
class CaeResultado {
  final String cae;
  final DateTime caeVencimiento;
  final int numeroComprobante;
  final TipoComprobanteArca tipo;
  final int puntoVenta;
  final String? observaciones;

  const CaeResultado({
    required this.cae,
    required this.caeVencimiento,
    required this.numeroComprobante,
    required this.tipo,
    required this.puntoVenta,
    this.observaciones,
  });

  bool get vigente => !DateTime.now().isAfter(caeVencimiento);
}
