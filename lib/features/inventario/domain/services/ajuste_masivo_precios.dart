import '../entities/medicamento.dart';

enum TipoAjustePrecio { porcentaje, montoFijo }

class AjustePrecio {
  const AjustePrecio.porcentaje(this.valor)
      : tipo = TipoAjustePrecio.porcentaje;

  const AjustePrecio.montoFijo(this.valor)
      : tipo = TipoAjustePrecio.montoFijo;

  final TipoAjustePrecio tipo;

  /// Valor firmado: positivo para aumento, negativo para descuento.
  final double valor;
}

class AjustePrecioPreview {
  const AjustePrecioPreview({
    required this.medicamento,
    required this.precioAnterior,
    required this.precioNuevo,
  });

  final Medicamento medicamento;
  final double precioAnterior;
  final double precioNuevo;

  double get diferencia => precioNuevo - precioAnterior;
}

abstract final class AjusteMasivoPrecios {
  static List<String> laboratoriosDisponibles(List<Medicamento> medicamentos) {
    final nombres = medicamentos
        .map((medicamento) => medicamento.laboratorio?.trim() ?? '')
        .where((nombre) => nombre.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return nombres;
  }

  static List<Medicamento> filtrarPorLaboratorio(
    List<Medicamento> medicamentos,
    String laboratorio,
  ) {
    final objetivo = laboratorio.trim().toLowerCase();
    if (objetivo.isEmpty) return const <Medicamento>[];
    return medicamentos
        .where(
          (medicamento) =>
              medicamento.activo &&
              (medicamento.laboratorio?.trim().toLowerCase() ?? '') == objetivo,
        )
        .toList()
      ..sort((a, b) => a.nombre.compareTo(b.nombre));
  }

  static double aplicar({
    required double precioActual,
    required AjustePrecio ajuste,
  }) {
    final resultado = ajuste.tipo == TipoAjustePrecio.porcentaje
        ? precioActual * (1 + ajuste.valor / 100)
        : precioActual + ajuste.valor;
    final sinNegativos = resultado < 0 ? 0.0 : resultado;
    return double.parse(sinNegativos.toStringAsFixed(2));
  }

  static List<AjustePrecioPreview> calcularPreview(
    List<Medicamento> medicamentos, {
    required String laboratorio,
    required AjustePrecio ajuste,
  }) {
    return filtrarPorLaboratorio(medicamentos, laboratorio)
        .map(
          (medicamento) => AjustePrecioPreview(
            medicamento: medicamento,
            precioAnterior: medicamento.precio,
            precioNuevo: aplicar(
              precioActual: medicamento.precio,
              ajuste: ajuste,
            ),
          ),
        )
        .toList();
  }

  static double total(
    Iterable<AjustePrecioPreview> preview, {
    required bool nuevo,
  }) {
    final suma = preview.fold<double>(
      0,
      (acumulado, item) =>
          acumulado + (nuevo ? item.precioNuevo : item.precioAnterior),
    );
    return double.parse(suma.toStringAsFixed(2));
  }
}
