import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';

void main() {
  group('Veterinario Entity', () {
    test('should create veterinario with required fields only', () {
      final veterinario = Veterinario(
        id: 'vet-id-123',
        nombre: 'Dr. García',
        activo: true,
        fechaAlta: DateTime.now(),
      );

      expect(veterinario.id, 'vet-id-123');
      expect(veterinario.nombre, 'Dr. García');
      expect(veterinario.activo, isTrue);
      expect(veterinario.especialidad, isNull);
      expect(veterinario.fechaBaja, isNull);
    });

    test('should create veterinario with optional fields', () {
      final fechaBaja = DateTime(2026, 1, 1);
      final veterinario = Veterinario(
        id: 'vet-id-123',
        nombre: 'Dra. Pérez',
        especialidad: 'Cirugía',
        activo: false,
        fechaAlta: DateTime.now(),
        fechaBaja: fechaBaja,
      );

      expect(veterinario.especialidad, 'Cirugía');
      expect(veterinario.activo, isFalse);
      expect(veterinario.fechaBaja, fechaBaja);
    });

    test('Veterinario.create() genera UUID v4, activo=true y fechaAlta', () {
      final veterinario = Veterinario.create(nombre: 'Dr. López');

      expect(veterinario.id, isNotEmpty);
      expect(veterinario.id.length, 36);
      expect(veterinario.id.contains('-'), isTrue);
      expect(veterinario.activo, isTrue);
      expect(veterinario.fechaAlta, isNotNull);
      expect(veterinario.especialidad, isNull);
    });

    test('Veterinario.create() acepta especialidad opcional', () {
      final veterinario = Veterinario.create(
        nombre: 'Dr. López',
        especialidad: 'Dermatología',
      );

      expect(veterinario.especialidad, 'Dermatología');
    });

    test('should throw ArgumentError when nombre is less than 2 characters', () {
      expect(
        () => Veterinario(
          id: 'vet-id',
          nombre: 'A',
          activo: true,
          fechaAlta: DateTime.now(),
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('Nombre debe tener al menos 2 caracteres'),
        )),
      );
    });

    test('should throw ArgumentError when nombre is empty after trim', () {
      expect(
        () => Veterinario(
          id: 'vet-id',
          nombre: '   ',
          activo: true,
          fechaAlta: DateTime.now(),
        ),
        throwsArgumentError,
      );
    });

    test('copyWith reemplaza únicamente los campos indicados', () {
      final original = Veterinario.create(nombre: 'Dr. García');
      final copia = original.copyWith(nombre: 'Dr. García Nuevo', activo: false);

      expect(copia.id, original.id);
      expect(copia.nombre, 'Dr. García Nuevo');
      expect(copia.activo, isFalse);
      expect(copia.fechaAlta, original.fechaAlta);
    });

    test('operator == compara por id', () {
      final v1 = Veterinario(
        id: 'same-id',
        nombre: 'Dr. A',
        activo: true,
        fechaAlta: DateTime.now(),
      );
      final v2 = Veterinario(
        id: 'same-id',
        nombre: 'Dr. B Distinto',
        activo: false,
        fechaAlta: DateTime.now(),
      );
      final v3 = Veterinario(
        id: 'other-id',
        nombre: 'Dr. A',
        activo: true,
        fechaAlta: DateTime.now(),
      );

      expect(v1, equals(v2));
      expect(v1, isNot(equals(v3)));
      expect(v1.hashCode, v2.hashCode);
    });
  });
}
