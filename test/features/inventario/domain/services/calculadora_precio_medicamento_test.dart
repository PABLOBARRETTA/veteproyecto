import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/inventario/domain/services/calculadora_precio_medicamento.dart';

void main() {
  group('CalculadoraPrecioMedicamento', () {
    test('costo cero da precio cero sin importar flete/ganancia/IVA', () {
      final precio = CalculadoraPrecioMedicamento.calcular(
        costoNeto: 0,
        porcentajeFlete: 10,
        porcentajeGanancia: 40,
        alicuotaIva: 21,
      );
      expect(precio, 0);
    });

    test('aplica flete y ganancia sobre el costo, e IVA al final', () {
      // costoConFlete = 100 * 1.10 = 110
      // precioNetoVenta = 110 * 1.40 = 154
      // precioFinal = 154 * 1.21 = 186.34
      final precio = CalculadoraPrecioMedicamento.calcular(
        costoNeto: 100,
        porcentajeFlete: 10,
        porcentajeGanancia: 40,
        alicuotaIva: 21,
      );
      expect(precio, 186.34);
    });

    test('sin flete ni ganancia, el IVA se aplica directo sobre el costo', () {
      final precio = CalculadoraPrecioMedicamento.calcular(
        costoNeto: 100,
        porcentajeFlete: 0,
        porcentajeGanancia: 0,
        alicuotaIva: 21,
      );
      expect(precio, 121.0);
    });

    test('redondea a 2 decimales', () {
      final precio = CalculadoraPrecioMedicamento.calcular(
        costoNeto: 33.33,
        porcentajeFlete: 7,
        porcentajeGanancia: 15,
        alicuotaIva: 10.5,
      );
      // costoConFlete = 33.33 * 1.07 = 35.6631
      // precioNetoVenta = 35.6631 * 1.15 = 41.012565
      // precioFinal = 41.012565 * 1.105 = 45.31888825 -> 45.32
      expect(precio, 45.32);
    });

    test('IVA e Ingresos Brutos se suman como alícuotas, no se componen', () {
      // precioNetoVenta = 100 * 1.0 * 1.0 = 100
      // alicuotaTotal = 21 + 3 = 24
      // precioFinal = 100 * 1.24 = 124 (NO 100 * 1.21 * 1.03 = 124.63)
      final precio = CalculadoraPrecioMedicamento.calcular(
        costoNeto: 100,
        porcentajeFlete: 0,
        porcentajeGanancia: 0,
        alicuotaIva: 21,
        porcentajeIngresosBrutos: 3,
      );
      expect(precio, 124.0);
    });
  });
}
