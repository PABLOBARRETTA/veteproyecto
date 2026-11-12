class NormalizarTelefonoUseCase {
  const NormalizarTelefonoUseCase();

  static final RegExp _soloDigitos = RegExp(r'\D');
  static final RegExp _e164Digitos = RegExp(r'^[1-9]\d{7,14}$');
  static final RegExp _formatoArgentina = RegExp(r'^549\d{10}$');

  String? call(String raw) {
    final input = raw.trim();
    if (input.isEmpty) return null;

    final digitos = input.replaceAll(_soloDigitos, '');
    if (digitos.isEmpty) return null;

    if (input.startsWith('+') &&
        !digitos.startsWith('54') &&
        _e164Digitos.hasMatch(digitos)) {
      return digitos;
    }

    var resto = digitos;
    if (resto.startsWith('00')) resto = resto.substring(2);
    if (resto.startsWith('54')) resto = resto.substring(2);
    if (resto.startsWith('9')) resto = resto.substring(1);
    if (resto.startsWith('0')) resto = resto.substring(1);
    resto = _quitarPrefijoMovil(resto);

    final normalizado = '549$resto';
    if (!_formatoArgentina.hasMatch(normalizado)) return null;
    return normalizado;
  }

  bool validarTelefono(String raw) => call(raw) != null;

  String _quitarPrefijoMovil(String numero) {
    if (numero.length != 12) return numero;
    for (final largoArea in const [2, 3, 4]) {
      final finPrefijo = largoArea + 2;
      if (finPrefijo > numero.length) continue;
      if (numero.substring(largoArea, finPrefijo) != '15') continue;
      final candidato =
          '${numero.substring(0, largoArea)}${numero.substring(finPrefijo)}';
      if (candidato.length == 10) return candidato;
    }
    return numero;
  }
}
