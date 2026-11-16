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
    String message = 'Credenciales inválidas',
  ]) : super(message);
}

/// El usuario existe pero está dado de baja (REQ-060/REQ-084).
class UsuarioInactivoException extends UsuarioException {
  const UsuarioInactivoException([
    String message = 'Usuario inactivo. Contactá al administrador',
  ]) : super(message);
}

/// Ya existe una cuenta con el email indicado (REQ-081).
class EmailDuplicadoException extends UsuarioException {
  const EmailDuplicadoException([
    String message = 'El email ya está registrado',
  ]) : super(message);
}

/// La operación dejaría la base sin administradores activos (REQ-083).
class UltimoAdministradorException extends UsuarioException {
  const UltimoAdministradorException([
    String message = 'Debe existir al menos un administrador activo',
  ]) : super(message);
}

/// Un administrador intentó darse de baja a sí mismo (REQ-083).
class AutobajaException extends UsuarioException {
  const AutobajaException([
    String message = 'No puede darse de baja a sí mismo',
  ]) : super(message);
}
