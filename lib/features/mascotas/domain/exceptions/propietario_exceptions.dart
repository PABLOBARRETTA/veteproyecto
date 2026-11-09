/// Excepción lanzada cuando un propietario no cumple las reglas de negocio
/// (REQ-002).
class PropietarioValidationException implements Exception {
  final String message;
  final String? field;

  PropietarioValidationException(this.message, {this.field});

  @override
  String toString() => 'PropietarioValidationException: $message';
}
