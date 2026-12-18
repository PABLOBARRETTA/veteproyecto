abstract class CobroException implements Exception {
  const CobroException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class CobroValidationException extends CobroException {
  const CobroValidationException(super.message, {this.field});

  final String? field;
}

class CobroNoEncontradoException extends CobroException {
  const CobroNoEncontradoException([
    super.message = 'La orden de cobro no existe',
  ]);
}

class CobroPersistenceException extends CobroException {
  const CobroPersistenceException(super.message);
}
