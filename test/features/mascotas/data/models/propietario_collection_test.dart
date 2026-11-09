import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/mascotas/data/models/propietarios_table.dart';

void main() {
  group('PropietarioCollection Serialization Tests', () {
    // Test 1: CRITICAL - Backwards Compatibility
    test('fromMap with missing dni and direccion keys returns null (backwards compatibility)', () {
      // Arrange - Simula un registro viejo sin los campos nuevos
      final map = {
        'id': '1',
        'nombre': 'Juan',
        'apellido': 'Pérez',
        'telefono': '1234567890',
        'email': 'juan@example.com',
        'estado': true,
        'fechaAlta': '2024-01-01T00:00:00.000',
        // NOTE: 'dni' and 'direccion' keys are MISSING (simula registro viejo)
      };
      
      // Act
      final propietario = PropietarioCollection.fromMap(map);
      
      // Assert
      expect(propietario.dni, isNull, reason: 'dni debe ser null cuando key falta');
      expect(propietario.direccion, isNull, reason: 'direccion debe ser null cuando key falta');
      expect(propietario.nombre, 'Juan', reason: 'Otros campos deben funcionar correctamente');
      expect(propietario.telefono, '1234567890', reason: 'Otros campos deben funcionar correctamente');
    });

    // Test 2: fromMap con dni y direccion válidos
    test('fromMap with valid dni and direccion returns correct values', () {
      // Arrange
      final map = {
        'id': '2',
        'nombre': 'María',
        'apellido': 'González',
        'dni': '12345678',
        'telefono': '0987654321',
        'email': 'maria@example.com',
        'direccion': 'Calle Falsa 123',
        'estado': true,
        'fechaAlta': '2024-02-01T00:00:00.000',
      };
      
      // Act
      final propietario = PropietarioCollection.fromMap(map);
      
      // Assert
      expect(propietario.dni, '12345678');
      expect(propietario.direccion, 'Calle Falsa 123');
      expect(propietario.nombre, 'María');
      expect(propietario.apellido, 'González');
    });

    // Test 3: toMap con dni = null, direccion = null
    test('toMap with null dni and direccion includes keys with null values', () {
      // Arrange
      final propietario = PropietarioCollection(
        id: '3',
        nombre: 'Carlos',
        apellido: 'Rodríguez',
        dni: null,
        telefono: '1112223333',
        email: 'carlos@example.com',
        direccion: null,
        fechaAlta: DateTime.parse('2024-03-01T00:00:00.000'),
      );
      
      // Act
      final map = propietario.toMap();
      
      // Assert
      expect(map.containsKey('dni'), isTrue, reason: 'Key dni debe estar presente');
      expect(map['dni'], isNull, reason: 'Valor de dni debe ser null');
      expect(map.containsKey('direccion'), isTrue, reason: 'Key direccion debe estar presente');
      expect(map['direccion'], isNull, reason: 'Valor de direccion debe ser null');
      expect(map['nombre'], 'Carlos');
    });

    // Test 4: toMap con dni y direccion válidos
    test('toMap with valid dni and direccion includes them correctly', () {
      // Arrange
      final propietario = PropietarioCollection(
        id: '4',
        nombre: 'Ana',
        apellido: 'Martínez',
        dni: '87654321',
        telefono: '4445556666',
        email: 'ana@example.com',
        direccion: 'Avenida Siempre Viva 742',
        fechaAlta: DateTime.parse('2024-04-01T00:00:00.000'),
      );
      
      // Act
      final map = propietario.toMap();
      
      // Assert
      expect(map['dni'], '87654321');
      expect(map['direccion'], 'Avenida Siempre Viva 742');
      expect(map['nombre'], 'Ana');
      expect(map['apellido'], 'Martínez');
    });

    // Test 5: Round-trip completo
    test('toMap -> fromMap preserves dni and direccion values', () {
      // Arrange
      final original = PropietarioCollection(
        id: '5',
        nombre: 'Luis',
        apellido: 'Fernández',
        dni: '11223344',
        telefono: '7778889999',
        email: 'luis@example.com',
        direccion: 'Boulevard Los Próceres 100',
        fechaAlta: DateTime.parse('2024-05-01T00:00:00.000'),
      );
      
      // Act - Serializar y deserializar
      final map = original.toMap();
      final reconstructed = PropietarioCollection.fromMap(map);
      
      // Assert - Verificar que todos los valores se preservaron
      expect(reconstructed.dni, original.dni);
      expect(reconstructed.direccion, original.direccion);
      expect(reconstructed.nombre, original.nombre);
      expect(reconstructed.apellido, original.apellido);
      expect(reconstructed.telefono, original.telefono);
      expect(reconstructed.email, original.email);
      expect(reconstructed.id, original.id);
    });
  });
}
