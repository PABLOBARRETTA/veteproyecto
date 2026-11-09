import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/data/models/mascotas_table.dart';

void main() {
  group('MascotaCollection - foto field serialization', () {
    // CRITICAL TEST - Backwards Compatibility
    test('fromMap with missing foto key returns null foto (backwards compatibility)', () {
      // Simula un registro viejo sin el campo 'foto'
      final map = {
        'id': '1',
        'nombre': 'Firulais',
        'especie': 'perro',
        'raza': 'Mestizo',
        'sexo': 'macho',
        'propietarioId': 'prop1',
        'estado': true,
        'fechaAlta': '2024-01-01T00:00:00.000',
        // NOTE: 'foto' key is MISSING (simula registro viejo)
      };

      final mascota = MascotaCollection.fromMap(map);

      expect(mascota.foto, isNull); // ✅ NO crash
      expect(mascota.nombre, 'Firulais'); // ✅ Otros campos OK
      expect(mascota.especie, Especie.perro);
    });

    test('fromMap with explicit null foto returns null foto', () {
      final map = {
        'id': '2',
        'nombre': 'Michi',
        'especie': 'gato',
        'sexo': 'hembra',
        'propietarioId': 'prop2',
        'estado': true,
        'fechaAlta': '2024-01-01T00:00:00.000',
        'foto': null, // Explícitamente null
      };

      final mascota = MascotaCollection.fromMap(map);

      expect(mascota.foto, isNull);
      expect(mascota.nombre, 'Michi');
    });

    test('fromMap with valid base64 foto returns foto correctly', () {
      const base64Image = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
      final map = {
        'id': '3',
        'nombre': 'Rex',
        'especie': 'perro',
        'sexo': 'macho',
        'propietarioId': 'prop3',
        'estado': true,
        'fechaAlta': '2024-01-01T00:00:00.000',
        'foto': base64Image,
      };

      final mascota = MascotaCollection.fromMap(map);

      expect(mascota.foto, base64Image);
      expect(mascota.nombre, 'Rex');
    });

    test('toMap with null foto includes foto key with null value', () {
      final mascota = MascotaCollection(
        id: '4',
        nombre: 'Luna',
        especie: Especie.gato,
        sexo: Sexo.hembra,
        propietarioId: 'prop4',
        foto: null, // Sin foto
      );

      final map = mascota.toMap();

      expect(map.containsKey('foto'), isTrue); // ✅ Key presente
      expect(map['foto'], isNull); // ✅ Valor null
    });

    test('toMap with base64 foto includes foto key with correct value', () {
      const base64Image = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
      final mascota = MascotaCollection(
        id: '5',
        nombre: 'Max',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: 'prop5',
        foto: base64Image,
      );

      final map = mascota.toMap();

      expect(map.containsKey('foto'), isTrue);
      expect(map['foto'], base64Image);
    });

    test('round-trip: toMap then fromMap preserves all fields including foto', () {
      const base64Image = 'data:image/png;base64,abc123xyz';
      final original = MascotaCollection(
        id: '6',
        nombre: 'Bobby',
        especie: Especie.perro,
        raza: 'Labrador',
        sexo: Sexo.macho,
        fechaNacimiento: DateTime(2020, 5, 15),
        peso: 25.5,
        foto: base64Image,
        propietarioId: 'prop6',
        estado: true,
        fechaAlta: DateTime(2024, 1, 1),
      );

      final map = original.toMap();
      final reconstructed = MascotaCollection.fromMap(map);

      expect(reconstructed.id, original.id);
      expect(reconstructed.nombre, original.nombre);
      expect(reconstructed.especie, original.especie);
      expect(reconstructed.raza, original.raza);
      expect(reconstructed.sexo, original.sexo);
      expect(reconstructed.fechaNacimiento, original.fechaNacimiento);
      expect(reconstructed.peso, original.peso);
      expect(reconstructed.foto, base64Image); // ✅ foto preservado
      expect(reconstructed.propietarioId, original.propietarioId);
      expect(reconstructed.estado, original.estado);
    });
  });
}
