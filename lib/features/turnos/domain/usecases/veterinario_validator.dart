class VeterinarioValidationException implements Exception {
  final String message;
  final String? field;

  const VeterinarioValidationException(this.message, {this.field});

  @override
  String toString() => field == null
      ? 'VeterinarioValidationException: $message'
      : 'VeterinarioValidationException: $message ($field)';
}

class VeterinarioValidator {
  static const int nombreMaxLength = 100;
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  const VeterinarioValidator._();

  static String? normalizar(String? valor) {
    final recortado = valor?.trim();
    return recortado == null || recortado.isEmpty ? null : recortado;
  }

  static String validateNombre(String? valor) {
    final nombre = normalizar(valor);
    if (nombre == null) {
      throw const VeterinarioValidationException(
        'El nombre es obligatorio',
        field: 'nombre',
      );
    }
    if (nombre.length < 2) {
      throw const VeterinarioValidationException(
        'El nombre debe tener al menos 2 caracteres',
        field: 'nombre',
      );
    }
    if (nombre.length > nombreMaxLength) {
      throw const VeterinarioValidationException(
        'Máximo $nombreMaxLength caracteres',
        field: 'nombre',
      );
    }
    return nombre;
  }

  static void validateEmail(String? valor) {
    final email = normalizar(valor);
    if (email != null && !_emailPattern.hasMatch(email)) {
      throw const VeterinarioValidationException(
        'El email no es válido',
        field: 'email',
      );
    }
  }
}
