import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/propietario_exceptions.dart';

void main() {
  group('PropietarioValidationException', () {
    test('expone message y field', () {
      final exception = PropietarioValidationException(
        'El nombre es obligatorio',
        field: 'nombre',
      );

      expect(exception.message, 'El nombre es obligatorio');
      expect(exception.field, 'nombre');
    });

    test('toString incluye el mensaje y permite field nulo', () {
      final exception = PropietarioValidationException('DNI inválido');

      expect(exception.toString(), contains('DNI inválido'));
      expect(exception.field, isNull);
    });
  });
}
