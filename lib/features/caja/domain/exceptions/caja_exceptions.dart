abstract class CajaException implements Exception {
  const CajaException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class CajaValidationException extends CajaException {
  const CajaValidationException(super.message, {this.field});

  final String? field;
}

class SesionCajaYaAbiertaException extends CajaException {
  const SesionCajaYaAbiertaException([
    super.message = 'Ya existe una sesión de caja abierta',
  ]);
}

class SesionCajaNoAbiertaException extends CajaException {
  const SesionCajaNoAbiertaException([
    super.message = 'No hay una sesión de caja abierta',
  ]);
}

class SesionCajaCerradaException extends CajaException {
  const SesionCajaCerradaException([
    super.message = 'La sesión de caja ya está cerrada',
  ]);
}

class CajaPersistenceException extends CajaException {
  const CajaPersistenceException(super.message);
}
