import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/data/models/veterinario_collection.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';

void main() {
  group('VeterinarioCollection', () {
    test('fromEntity/toEntity round-trip con todos los campos presentes', () {
      final veterinario = Veterinario(
        id: 'vet-1',
        nombre: 'Dra. Pérez',
        especialidad: 'Cirugía',
        activo: false,
        fechaAlta: DateTime(2026, 1, 1),
        fechaBaja: DateTime(2026, 9, 1),
      );

      final collection = VeterinarioCollection.fromEntity(veterinario);
      final result = collection.toEntity();

      expect(result.id, veterinario.id);
      expect(result.nombre, veterinario.nombre);
      expect(result.especialidad, veterinario.especialidad);
      expect(result.activo, veterinario.activo);
      expect(result.fechaAlta, veterinario.fechaAlta);
      expect(result.fechaBaja, veterinario.fechaBaja);
    });

    test('fromEntity/toEntity round-trip con campos nullable en null', () {
      final veterinario = Veterinario(
        id: 'vet-2',
        nombre: 'Dr. Gómez',
        activo: true,
        fechaAlta: DateTime(2026, 2, 1),
      );

      final collection = VeterinarioCollection.fromEntity(veterinario);
      final result = collection.toEntity();

      expect(result.especialidad, isNull);
      expect(result.fechaBaja, isNull);
      expect(result.id, veterinario.id);
      expect(result.activo, isTrue);
    });

    test('toEntity preserva el valor booleano activo tras round-trip', () {
      final collection = VeterinarioCollection(
        id: 'vet-3',
        nombre: 'Dra. Ruiz',
        activo: false,
        fechaAlta: DateTime(2026, 3, 1),
      );

      final entity = collection.toEntity();

      expect(entity.activo, isFalse);
    });
  });
}
