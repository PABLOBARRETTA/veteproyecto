/// Base de las excepciones de negocio del módulo de usuarios.
abstract class UsuarioException implements Exception {
  const UsuarioException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Los datos del usuario no cumplen las reglas de REQ-081/REQ-082.
class UsuarioValidationException extends UsuarioException {
  const UsuarioValidationException(super.message, {this.field});

  final String? field;

  @override
  String toString() => 'UsuarioValidationException: $message';
}

/// Email o contraseña incorrectos (REQ-060).
class CredencialesInvalidasException extends UsuarioException {
  const CredencialesInvalidasException([
    super.message = 'Credenciales inválidas',
  ]);
}

/// El usuario existe pero está dado de baja (REQ-060/REQ-084).
class UsuarioInactivoException extends UsuarioException {
  const UsuarioInactivoException([
    super.message = 'Usuario inactivo. Contactá al administrador',
  ]);
}

/// Ya existe una cuenta con el email indicado (REQ-081).
class EmailDuplicadoException extends UsuarioException {
  const EmailDuplicadoException([
    super.message = 'El email ya está registrado',
  ]);
}

/// La operación dejaría la base sin administradores activos (REQ-083).
class UltimoAdministradorException extends UsuarioException {
  const UltimoAdministradorException([
    super.message = 'Debe existir al menos un administrador activo',
  ]);
}

/// Un administrador intentó darse de baja a sí mismo (REQ-083).
class AutobajaException extends UsuarioException {
  const AutobajaException([
    super.message = 'No puede darse de baja a sí mismo',
  ]);
}

/// No se pudo completar el envío del email de recuperación de contraseña.
class RecuperacionPasswordException extends UsuarioException {
  const RecuperacionPasswordException([
    super.message =
        'No pudimos enviar el email de recuperación. Intentá de nuevo en unos minutos.',
  ]);
}

/// No se pudo fijar la nueva contraseña durante la recuperación.
class RestablecerPasswordException extends UsuarioException {
  const RestablecerPasswordException([
    super.message =
        'No pudimos actualizar la contraseña. El enlace puede haber expirado; '
        'solicitá uno nuevo.',
  ]);
}
