import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Deriva y verifica hashes de contraseñas (REQ-061).
///
/// Solo se persisten el `salt` aleatorio y el hash derivado. La contraseña en
/// claro nunca se almacena ni se compara directamente.
class PasswordHasher {
  const PasswordHasher({this.iteraciones = 20000});

  static const int _saltBytes = 16;

  /// Cantidad de repeticiones de SHA-256 sobre el digest acumulado.
  final int iteraciones;

  /// Genera un salt aleatorio de 16 bytes codificado en base64Url.
  String generarSalt() {
    final random = Random.secure();
    final bytes = Uint8List(_saltBytes);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = random.nextInt(256);
    }
    return base64UrlEncode(bytes);
  }

  /// Deriva el hash de [password] usando [salt].
  ///
  /// La primera vuelta hashea `salt + password`; cada vuelta siguiente
  /// re-hashea el digest anterior junto al salt.
  String hashear(String password, String salt) {
    var digest = sha256.convert(utf8.encode('$salt$password'));
    final saltBytes = utf8.encode(salt);

    for (var i = 1; i < iteraciones; i++) {
      digest = sha256.convert(<int>[...digest.bytes, ...saltBytes]);
    }

    return base64UrlEncode(digest.bytes);
  }

  /// Compara en tiempo constante el hash derivado con [hashAlmacenado].
  bool verificar(String password, String salt, String hashAlmacenado) {
    final calculado = hashear(password, salt);
    return _compararTiempoConstante(calculado, hashAlmacenado);
  }

  bool _compararTiempoConstante(String a, String b) {
    if (a.length != b.length) return false;

    var diferencia = 0;
    for (var i = 0; i < a.length; i++) {
      diferencia |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diferencia == 0;
  }
}
