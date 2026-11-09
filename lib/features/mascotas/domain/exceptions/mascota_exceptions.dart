/// Excepción lanzada cuando una mascota no cumple las reglas de negocio
/// (REQ-013, REQ-014, REQ-015 y REQ-016).
class MascotaValidationException implements Exception {
  final String message;
  final String? field;

  MascotaValidationException(this.message, {this.field});

  @override
  String toString() => 'MascotaValidationException: $message';
}
