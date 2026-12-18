import 'package:veteproyecto/core/config/arca_config.dart';
import 'package:veteproyecto/features/inventario/domain/entities/factura_arca.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';

class ArcaDraftBuilder {
  const ArcaDraftBuilder(this._config);
  final ArcaConfig _config;

  /// Construye el borrador de comprobante a partir del carrito actual.
  /// - Determina tipo A/B/C según condición IVA del emisor y receptor.
  /// - Desglosa IVA por alícuota (21%, 10.5%, etc.) desde los ítems.
  ComprobanteFiscalDraft build({
    required List<ArcaLineaVenta> lineas,
    Propietario? propietario,
    CondicionIvaReceptor? condicionIvaReceptor,
    TipoComprobanteArca? tipoForzado,
    String? observaciones,
  }) {
    final receptorCondicion =
        condicionIvaReceptor ?? _inferirCondicion(propietario);
    final tipo = tipoForzado ?? _tipoPorCondiciones(receptorCondicion);
    final doc = _documentoDe(propietario, receptorCondicion);

    // Agrupar por alícuota
    final Map<double, double> netoPorAlicuota = {};
    for (final l in lineas) {
      netoPorAlicuota.update(
        l.alicuotaIva,
        (v) => v + l.neto,
        ifAbsent: () => l.neto,
      );
    }
    final alicuotas = <AlicuotaIvaArca>[];
    double netoTotal = 0;
    double ivaTotal = 0;
    for (final entry in netoPorAlicuota.entries) {
      final base = _round2(entry.value);
      final importe = _round2(base * entry.key / 100);
      netoTotal += base;
      ivaTotal += importe;
      alicuotas.add(AlicuotaIvaArca(
        idAfip: AlicuotaIvaArca.idPorPorcentaje(entry.key),
        porcentaje: entry.key,
        baseImponible: base,
        importe: importe,
      ));
    }
    netoTotal = _round2(netoTotal);
    ivaTotal = _round2(ivaTotal);
    final total = _round2(netoTotal + ivaTotal);

    return ComprobanteFiscalDraft(
      tipo: tipo,
      puntoVenta: _config.puntoVenta,
      tipoDocumentoReceptor: doc.$1,
      numeroDocumentoReceptor: doc.$2,
      condicionIvaReceptor: receptorCondicion,
      fechaComprobante: DateTime.now(),
      importeNeto: netoTotal,
      importeIva: ivaTotal,
      importeTotal: total,
      alicuotas: alicuotas,
      observaciones: observaciones,
    );
  }

  CondicionIvaReceptor _inferirCondicion(Propietario? p) {
    final condicion = p?.condicionIva;
    if (condicion != null) {
      return _mapearCondicion(condicion);
    }
    if (p == null) return CondicionIvaReceptor.consumidorFinal;
    // Fallback legacy: sin condición IVA cargada, se infiere desde el DNI.
    final dni = _soloDigitos(p.dni);
    if (dni.length == 11) return CondicionIvaReceptor.responsableInscripto;
    return CondicionIvaReceptor.consumidorFinal;
  }

  CondicionIvaReceptor _mapearCondicion(CondicionIva condicion) {
    switch (condicion) {
      case CondicionIva.responsableInscripto:
        return CondicionIvaReceptor.responsableInscripto;
      case CondicionIva.monotributo:
        return CondicionIvaReceptor.monotributo;
      case CondicionIva.exento:
        return CondicionIvaReceptor.exento;
      case CondicionIva.consumidorFinal:
        return CondicionIvaReceptor.consumidorFinal;
    }
  }

  (TipoDocumentoArca, String) _documentoDe(
      Propietario? p, CondicionIvaReceptor condicion) {
    // El CUIT real cargado en el propietario tiene prioridad sobre el DNI.
    final cuit = _soloDigitos(p?.cuit);
    if (cuit.length == 11) return (TipoDocumentoArca.cuit, cuit);

    if (p == null) return (TipoDocumentoArca.sinIdentificar, '0');

    final dni = _soloDigitos(p.dni);
    if (condicion == CondicionIvaReceptor.consumidorFinal) {
      if (dni.isEmpty) return (TipoDocumentoArca.sinIdentificar, '0');
      if (dni.length == 11) return (TipoDocumentoArca.cuit, dni);
      return (TipoDocumentoArca.dni, dni);
    }
    if (dni.length == 11) return (TipoDocumentoArca.cuit, dni);
    if (dni.isNotEmpty) return (TipoDocumentoArca.dni, dni);
    return (TipoDocumentoArca.sinIdentificar, '0');
  }

  static String _soloDigitos(String? valor) =>
      (valor ?? '').replaceAll(RegExp(r'[^0-9]'), '');

  TipoComprobanteArca _tipoPorCondiciones(CondicionIvaReceptor receptor) {
    final emisorRi = _config.condicionIvaEmisor
            .toLowerCase()
            .contains('responsable inscripto') &&
        !_config.condicionIvaEmisor.toLowerCase().contains('monotributo');
    if (emisorRi) {
      return receptor == CondicionIvaReceptor.responsableInscripto
          ? TipoComprobanteArca.facturaA
          : TipoComprobanteArca.facturaB;
    }
    // Monotributo / exento emisor => Factura C
    return TipoComprobanteArca.facturaC;
  }

  static double _round2(double v) => double.parse(v.toStringAsFixed(2));
}

/// Línea de venta con datos fiscales necesarios para el desglose.
class ArcaLineaVenta {
  final String descripcion;
  final int cantidad;
  final double precioUnitarioFinal; // precio con IVA (lo que cobra la vet)
  final double alicuotaIva;

  const ArcaLineaVenta({
    required this.descripcion,
    required this.cantidad,
    required this.precioUnitarioFinal,
    required this.alicuotaIva,
  });

  /// Neto sin IVA para esta línea (base imponible).
  double get neto => cantidad * precioUnitarioFinal / (1 + alicuotaIva / 100);
}
