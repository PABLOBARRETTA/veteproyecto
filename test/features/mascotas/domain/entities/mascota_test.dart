import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';

void main() {
  group('Mascota Entity - Campo foto', () {
    test('Constructor accepts null foto', () {
      // Arrange & Act
      final mascota = Mascota(
        id: '1',
        nombre: 'Firulais',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: 'prop-1',
        fechaAlta: DateTime(2024, 1, 1),
        foto: null, // Campo que aún no existe - debe fallar
      );

      // Assert
      expect(mascota.foto, isNull);
    });

    test('Constructor accepts valid base64 foto', () {
      // Arrange
      const base64Sample = 
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

      // Act
      final mascota = Mascota(
        id: '2',
        nombre: 'Michi',
        especie: Especie.gato,
        sexo: Sexo.hembra,
        propietarioId: 'prop-2',
        fechaAlta: DateTime(2024, 2, 1),
        foto: base64Sample, // Campo que aún no existe - debe fallar
      );

      // Assert
      expect(mascota.foto, isNotNull);
      expect(mascota.foto, isA<String>());
      expect(mascota.foto, equals(base64Sample));
    });

    test('copyWith updates only foto without affecting other fields', () {
      // Arrange
      final original = Mascota(
        id: '3',
        nombre: 'Rex',
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: 'prop-3',
        fechaAlta: DateTime(2024, 3, 1),
        foto: null,
      );
      const newFoto = 'base64stringExample';

      // Act
      final updated = original.copyWith(foto: newFoto); // copyWith con foto - debe fallar

      // Assert
      expect(updated.foto, equals(newFoto));
      expect(updated.nombre, equals('Rex'));
      expect(updated.id, equals('3'));
      expect(updated.especie, equals(Especie.perro));
      expect(updated.sexo, equals(Sexo.macho));
    });

    test('Two mascotas with different foto are not equal', () {
      // Arrange
      final mascota1 = Mascota(
        id: '4',
        nombre: 'Luna',
        especie: Especie.gato,
        sexo: Sexo.hembra,
        propietarioId: 'prop-4',
        fechaAlta: DateTime(2024, 4, 1),
        foto: 'foto1base64',
      );

      final mascota2 = Mascota(
        id: '4',
        nombre: 'Luna',
        especie: Especie.gato,
        sexo: Sexo.hembra,
        propietarioId: 'prop-4',
        fechaAlta: DateTime(2024, 4, 1),
        foto: 'foto2base64',
      );

      // Assert
      expect(mascota1, isNot(equals(mascota2)));
    });
  });

  group('Mascota Entity - Gaps de dominio', () {
    Mascota buildMascota({
      String id = '1',
      String nombre = 'Firulais',
      DateTime? fechaNacimiento,
      double? peso,
      bool estado = true,
    }) {
      return Mascota(
        id: id,
        nombre: nombre,
        especie: Especie.perro,
        sexo: Sexo.macho,
        propietarioId: 'prop-1',
        fechaNacimiento: fechaNacimiento,
        peso: peso,
        estado: estado,
        fechaAlta: DateTime(2024, 1, 1),
      );
    }

    test('isActive refleja el estado', () {
      expect(buildMascota(estado: true).isActive, isTrue);
      expect(buildMascota(estado: false).isActive, isFalse);
    });

    test('age y ageDescription son null sin fecha de nacimiento', () {
      final mascota = buildMascota();

      expect(mascota.age, isNull);
      expect(mascota.ageDescription, isNull);
    });

    test('age calcula años cumplidos', () {
      final hoy = DateTime.now();
      final mascota = buildMascota(
        fechaNacimiento: DateTime(hoy.year - 6, hoy.month, hoy.day),
      );

      expect(mascota.age, 6);
    });

    test('age no cuenta el año si aún no llegó el cumpleaños', () {
      final hoy = DateTime.now();
      final cumpleFuturo = DateTime(hoy.year - 5, hoy.month, hoy.day)
          .add(const Duration(days: 1));
      final mascota = buildMascota(fechaNacimiento: cumpleFuturo);

      expect(mascota.age, 4);
    });

    test('ageDescription incluye años y meses', () {
      final hoy = DateTime.now();
      final fecha = DateTime(hoy.year - 2, hoy.month, hoy.day);
      final mascota = buildMascota(fechaNacimiento: fecha);

      expect(mascota.ageDescription, '2 años');
    });

    test('Mascota.empty crea una entidad vacía válida para formularios', () {
      final mascota = Mascota.empty();

      expect(mascota.id, isEmpty);
      expect(mascota.nombre, isEmpty);
      expect(mascota.propietarioId, isEmpty);
      expect(mascota.estado, isTrue);
      expect(mascota.especie, Especie.perro);
      expect(mascota.sexo, Sexo.macho);
    });

    test('== y hashCode comparan por valor', () {
      final a = buildMascota();
      final b = buildMascota();

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });

    test('toString incluye el nombre', () {
      expect(buildMascota().toString(), contains('Firulais'));
    });
  });
}
