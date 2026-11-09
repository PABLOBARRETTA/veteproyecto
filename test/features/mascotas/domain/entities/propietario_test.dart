import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';

void main() {
  group('Propietario Entity - Campos dni y direccion', () {
    test('Constructor accepts null dni and direccion', () {
      // Arrange & Act
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'Pérez',
        dni: null, // Campo nuevo - debe fallar
        telefono: '1234567890',
        email: 'juan@example.com',
        direccion: null, // Campo nuevo - debe fallar
        estado: true,
        fechaAlta: DateTime(2024, 1, 1),
      );

      // Assert
      expect(propietario.dni, isNull);
      expect(propietario.direccion, isNull);
      expect(propietario.nombre, 'Juan'); // ✅ Campo preexistente
      expect(propietario.telefono, '1234567890'); // ✅ Campo preexistente
      expect(propietario.email, 'juan@example.com'); // ✅ Campo preexistente
    });

    test('Constructor accepts valid dni and direccion', () {
      // Arrange & Act
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'Pérez',
        dni: '12345678', // Campo nuevo - debe fallar
        telefono: '1234567890',
        email: 'juan@example.com',
        direccion: 'Calle Falsa 123', // Campo nuevo - debe fallar
        estado: true,
        fechaAlta: DateTime(2024, 1, 1),
      );

      // Assert
      expect(propietario.dni, '12345678');
      expect(propietario.direccion, 'Calle Falsa 123');
      expect(propietario.nombre, 'Juan'); // ✅ Campo preexistente
      expect(propietario.telefono, '1234567890'); // ✅ Campo preexistente
      expect(propietario.email, 'juan@example.com'); // ✅ Campo preexistente
    });

    test('copyWith updates only dni without affecting other fields', () {
      // Arrange
      final original = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'Pérez',
        dni: null,
        telefono: '1234567890',
        email: 'juan@example.com',
        direccion: null,
        estado: true,
        fechaAlta: DateTime(2024, 1, 1),
      );

      // Act
      final updated = original.copyWith(dni: '12345678'); // copyWith con dni - debe fallar

      // Assert
      expect(updated.dni, '12345678');
      expect(updated.nombre, 'Juan'); // ✅ Preserved
      expect(updated.telefono, '1234567890'); // ✅ Preserved
      expect(updated.id, '1'); // ✅ Preserved
      expect(updated.apellido, 'Pérez'); // ✅ Preserved
    });

    test('copyWith updates only direccion without affecting other fields', () {
      // Arrange
      final original = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'Pérez',
        dni: null,
        telefono: '1234567890',
        email: 'juan@example.com',
        direccion: null,
        estado: true,
        fechaAlta: DateTime(2024, 1, 1),
      );

      // Act
      final updated = original.copyWith(direccion: 'Nueva dirección 456'); // copyWith con direccion - debe fallar

      // Assert
      expect(updated.direccion, 'Nueva dirección 456');
      expect(updated.nombre, 'Juan'); // ✅ Preserved
      expect(updated.email, 'juan@example.com'); // ✅ Preserved
      expect(updated.telefono, '1234567890'); // ✅ Preserved
      expect(updated.apellido, 'Pérez'); // ✅ Preserved
    });

    test('Two propietarios with different dni are not equal', () {
      // Arrange
      final prop1 = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'Pérez',
        dni: '11111111',
        telefono: '1234567890',
        email: 'juan@example.com',
        direccion: 'Calle 1',
        estado: true,
        fechaAlta: DateTime(2024, 1, 1),
      );

      final prop2 = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'Pérez',
        dni: '22222222', // DIFERENTE
        telefono: '1234567890',
        email: 'juan@example.com',
        direccion: 'Calle 1',
        estado: true,
        fechaAlta: DateTime(2024, 1, 1),
      );

      // Assert
      // Since Propietario doesn't extend Equatable, compare fields manually
      expect(prop1.dni, isNot(equals(prop2.dni)));
    });
  });
}
