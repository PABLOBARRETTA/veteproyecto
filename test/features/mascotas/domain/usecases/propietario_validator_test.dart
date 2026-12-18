import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/propietario_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/propietario_validator.dart';

Propietario _propietario({
  String nombre = 'Juan',
  String apellido = 'Pérez',
  String telefono = '5551234',
  String? dni,
  String? cuit,
}) {
  return Propietario(
    id: 'p1',
    nombre: nombre,
    apellido: apellido,
    telefono: telefono,
    dni: dni,
    cuit: cuit,
    fechaAlta: DateTime(2024, 1, 1),
  );
}

void main() {
  group('PropietarioValidator — campos obligatorios (REQ-002)', () {
    test('acepta un propietario con datos válidos', () {
      expect(
        () => PropietarioValidator.validate(_propietario()),
        returnsNormally,
      );
    });

    test('rechaza nombre vacío', () {
      expect(
        () => PropietarioValidator.validate(_propietario(nombre: '   ')),
        throwsA(
          isA<PropietarioValidationException>()
              .having((e) => e.field, 'field', 'nombre'),
        ),
      );
    });

    test('rechaza apellido vacío', () {
      expect(
        () => PropietarioValidator.validate(_propietario(apellido: '')),
        throwsA(
          isA<PropietarioValidationException>()
              .having((e) => e.field, 'field', 'apellido'),
        ),
      );
    });

    test('rechaza teléfono vacío', () {
      expect(
        () => PropietarioValidator.validate(_propietario(telefono: '  ')),
        throwsA(
          isA<PropietarioValidationException>()
              .having((e) => e.field, 'field', 'telefono'),
        ),
      );
    });
  });

  group('PropietarioValidator — DNI opcional (REQ-002)', () {
    test('acepta DNI nulo', () {
      expect(
        () => PropietarioValidator.validate(_propietario(dni: null)),
        returnsNormally,
      );
    });

    test('acepta DNI de 7 y 8 dígitos', () {
      expect(
        () => PropietarioValidator.validate(_propietario(dni: '1234567')),
        returnsNormally,
      );
      expect(
        () => PropietarioValidator.validate(_propietario(dni: '12345678')),
        returnsNormally,
      );
    });

    test('rechaza DNI de 6 dígitos', () {
      expect(
        () => PropietarioValidator.validate(_propietario(dni: '123456')),
        throwsA(
          isA<PropietarioValidationException>()
              .having((e) => e.field, 'field', 'dni'),
        ),
      );
    });

    test('rechaza DNI con letras', () {
      expect(
        () => PropietarioValidator.validate(_propietario(dni: '1234abcd')),
        throwsA(
          isA<PropietarioValidationException>()
              .having((e) => e.field, 'field', 'dni'),
        ),
      );
    });
  });

  group('PropietarioValidator — CUIT opcional', () {
    test('acepta CUIT nulo o vacío', () {
      expect(
        () => PropietarioValidator.validate(_propietario(cuit: null)),
        returnsNormally,
      );
      expect(
        () => PropietarioValidator.validate(_propietario(cuit: '')),
        returnsNormally,
      );
    });

    test('acepta CUIT de 11 dígitos', () {
      expect(
        () => PropietarioValidator.validate(_propietario(cuit: '20123456789')),
        returnsNormally,
      );
    });

    test('rechaza CUIT con longitud incorrecta o no numérico', () {
      expect(
        () => PropietarioValidator.validate(_propietario(cuit: '2012345678')),
        throwsA(
          isA<PropietarioValidationException>()
              .having((e) => e.field, 'field', 'cuit'),
        ),
      );
      expect(
        () => PropietarioValidator.validate(_propietario(cuit: '20-12345678-9')),
        throwsA(
          isA<PropietarioValidationException>()
              .having((e) => e.field, 'field', 'cuit'),
        ),
      );
    });
  });
}
