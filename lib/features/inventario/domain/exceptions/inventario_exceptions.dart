abstract class InventarioException implements Exception {
  const InventarioException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class InventarioValidationException extends InventarioException {
  const InventarioValidationException(super.message, {this.field});

  final String? field;
}

class UsuarioVentaInvalidoException extends InventarioException {
  const UsuarioVentaInvalidoException(super.message);
}

class StockInsuficienteException extends InventarioException {
  const StockInsuficienteException(super.message);
}

class MedicamentoNoDisponibleException extends InventarioException {
  const MedicamentoNoDisponibleException(super.message);
}

class InventarioPersistenceException extends InventarioException {
  const InventarioPersistenceException(super.message);
}
