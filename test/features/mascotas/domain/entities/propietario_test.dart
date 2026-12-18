import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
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

  group('Propietario.copyWith — limpiar campos opcionales (REQ-002 Esc.3)', () {
    final base = Propietario(
      id: 'p1',
      nombre: 'Juan',
      apellido: 'Pérez',
      dni: '12345678',
      telefono: '555',
      email: 'juan@example.com',
      direccion: 'Calle 1',
      estado: false,
      fechaAlta: DateTime(2024, 1, 1),
      fechaBaja: DateTime(2024, 2, 1),
    );

    test('clearDni deja dni nulo sin tocar el resto', () {
      final updated = base.copyWith(clearDni: true);

      expect(updated.dni, isNull);
      expect(updated.email, 'juan@example.com');
      expect(updated.direccion, 'Calle 1');
      expect(updated.fechaBaja, DateTime(2024, 2, 1));
    });

    test('clearEmail deja email nulo y conserva el dni', () {
      final updated = base.copyWith(clearEmail: true);

      expect(updated.email, isNull);
      expect(updated.dni, '12345678');
    });

    test('clearDireccion deja direccion nula', () {
      final updated = base.copyWith(clearDireccion: true);

      expect(updated.direccion, isNull);
      expect(updated.email, 'juan@example.com');
    });

    test('clearFechaBaja deja fechaBaja nula y conserva estado', () {
      final updated = base.copyWith(clearFechaBaja: true);

      expect(updated.fechaBaja, isNull);
      expect(updated.estado, isFalse);
    });

    test('sin flags conserva todos los valores originales', () {
      final updated = base.copyWith(nombre: 'Pedro');

      expect(updated.nombre, 'Pedro');
      expect(updated.dni, '12345678');
      expect(updated.email, 'juan@example.com');
      expect(updated.direccion, 'Calle 1');
      expect(updated.fechaBaja, DateTime(2024, 2, 1));
    });
  });

  group('Propietario Entity — campos fiscales (cuit, condicionIva)', () {
    test('constructor acepta campos fiscales nulos', () {
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'Pérez',
        telefono: '123',
        fechaAlta: DateTime(2024, 1, 1),
      );

      expect(propietario.cuit, isNull);
      expect(propietario.condicionIva, isNull);
    });

    test('constructor acepta cuit y condicionIva válidos', () {
      final propietario = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'Pérez',
        telefono: '123',
        cuit: '20123456789',
        condicionIva: CondicionIva.responsableInscripto,
        fechaAlta: DateTime(2024, 1, 1),
      );

      expect(propietario.cuit, '20123456789');
      expect(propietario.condicionIva, CondicionIva.responsableInscripto);
    });

    test('copyWith actualiza cuit y condicionIva sin tocar el resto', () {
      final original = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'Pérez',
        telefono: '123',
        fechaAlta: DateTime(2024, 1, 1),
      );

      final updated = original.copyWith(
        cuit: '20123456789',
        condicionIva: CondicionIva.monotributo,
      );

      expect(updated.cuit, '20123456789');
      expect(updated.condicionIva, CondicionIva.monotributo);
      expect(updated.nombre, 'Juan');
      expect(updated.telefono, '123');
    });

    test('clearCuit y clearCondicionIva dejan los campos nulos', () {
      final original = Propietario(
        id: '1',
        nombre: 'Juan',
        apellido: 'Pérez',
        telefono: '123',
        cuit: '20123456789',
        condicionIva: CondicionIva.exento,
        fechaAlta: DateTime(2024, 1, 1),
      );

      final updated =
          original.copyWith(clearCuit: true, clearCondicionIva: true);

      expect(updated.cuit, isNull);
      expect(updated.condicionIva, isNull);
      expect(updated.nombre, 'Juan');
    });
  });
}
