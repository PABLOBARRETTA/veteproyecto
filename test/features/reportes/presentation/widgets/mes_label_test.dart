import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/reportes/presentation/widgets/mes_label.dart';

void main() {
  test('mesLabel devuelve etiquetas deterministas de enero a diciembre', () {
    const esperados = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];

    for (var mes = 1; mes <= 12; mes++) {
      expect(mesLabel(DateTime(2026, mes, 1)), esperados[mes - 1]);
    }
  });
}
