import 'package:intl/intl.dart';

/// Formateo de montos en pesos argentinos para el dashboard financiero.
class FormatoMoneda {
  FormatoMoneda._();

  static final NumberFormat _formato = NumberFormat.currency(
    locale: 'es_AR',
    symbol: r'$',
    decimalDigits: 2,
  );

  /// Devuelve el monto formateado, por ejemplo `$ 1.234,56`.
  static String formatear(num valor) => _formato.format(valor);
}
