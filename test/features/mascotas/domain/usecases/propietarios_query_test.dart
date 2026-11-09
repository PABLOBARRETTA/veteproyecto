import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/propietarios_query.dart';

Propietario _propietario({
  required String id,
  required String nombre,
  required String apellido,
  String? dni,
  bool estado = true,
}) {
  return Propietario(
    id: id,
    nombre: nombre,
    apellido: apellido,
    dni: dni,
    telefono: '555',
    estado: estado,
    fechaAlta: DateTime(2025, 1, 1),
    fechaBaja: estado ? null : DateTime(2025, 2, 1),
  );
}

List<Propietario> _many(int count) {
  return List.generate(
    count,
    (i) => _propietario(
      id: 'id-$i',
      nombre: 'Nombre ${i.toString().padLeft(2, '0')}',
      apellido: 'Apellido ${i.toString().padLeft(2, '0')}',
    ),
  );
}

void main() {
  group('REQ-007 — paginación', () {
    test('primera página excluye inactivos y usa el tamaño por defecto', () {
      final propietarios = [
        ..._many(25),
        _propietario(
          id: 'inactivo',
          nombre: 'Zeta',
          apellido: 'Zeta',
          estado: false,
        ),
      ];

      final result = queryPropietarios(
        propietarios: propietarios,
        query: const PropietariosQuery(),
      );

      expect(result.totalItems, 25);
      expect(result.items, hasLength(20));
      expect(result.totalPages, 2);
      expect(result.page, 1);
      expect(result.items.first.apellido, 'Apellido 00');
      expect(result.items.last.apellido, 'Apellido 19');
      expect(result.hasPreviousPage, isFalse);
      expect(result.hasNextPage, isTrue);
      expect(result.firstItemNumber, 1);
      expect(result.lastItemNumber, 20);
    });

    test('la última página devuelve el remanente', () {
      final result = queryPropietarios(
        propietarios: _many(25),
        query: const PropietariosQuery(page: 2),
      );

      expect(result.items, hasLength(5));
      expect(result.items.first.apellido, 'Apellido 20');
      expect(result.items.last.apellido, 'Apellido 24');
      expect(result.page, 2);
      expect(result.hasNextPage, isFalse);
      expect(result.hasPreviousPage, isTrue);
      expect(result.firstItemNumber, 21);
      expect(result.lastItemNumber, 25);
    });

    test('clampea páginas fuera de rango', () {
      final high = queryPropietarios(
        propietarios: _many(25),
        query: const PropietariosQuery(page: 99),
      );
      final low = queryPropietarios(
        propietarios: _many(25),
        query: const PropietariosQuery(page: 0),
      );

      expect(high.page, 2);
      expect(high.items, hasLength(5));
      expect(low.page, 1);
      expect(low.items, hasLength(20));
    });

    test('una lista vacía produce un resultado vacío coherente', () {
      final result = queryPropietarios(
        propietarios: const [],
        query: const PropietariosQuery(),
      );

      expect(result.isEmpty, isTrue);
      expect(result.totalItems, 0);
      expect(result.totalPages, 0);
      expect(result.page, 1);
      expect(result.firstItemNumber, 0);
      expect(result.lastItemNumber, 0);
    });
  });

  group('REQ-006 — filtro de inactivos', () {
    test('incluye inactivos solo cuando showInactive es true', () {
      final propietarios = [
        _propietario(id: 'a', nombre: 'Ana', apellido: 'Alvarez'),
        _propietario(id: 'b', nombre: 'Beto', apellido: 'Bravo'),
        _propietario(
          id: 'c',
          nombre: 'Caro',
          apellido: 'Costa',
          estado: false,
        ),
      ];

      final onlyActive = queryPropietarios(
        propietarios: propietarios,
        query: const PropietariosQuery(),
      );
      final withInactive = queryPropietarios(
        propietarios: propietarios,
        query: const PropietariosQuery(showInactive: true),
      );

      expect(onlyActive.totalItems, 2);
      expect(withInactive.totalItems, 3);
      expect(withInactive.items.map((p) => p.id), contains('c'));
    });
  });

  group('REQ-005 — búsqueda parcial', () {
    final propietarios = [
      _propietario(id: 'a', nombre: 'Juan', apellido: 'Pérez', dni: '12345678'),
      _propietario(id: 'b', nombre: 'María', apellido: 'López', dni: '87654321'),
      _propietario(id: 'c', nombre: 'Pedro', apellido: 'Gómez', dni: '11223344'),
    ];

    test('coincide por nombre sin distinguir mayúsculas', () {
      final result = queryPropietarios(
        propietarios: propietarios,
        query: const PropietariosQuery(search: 'MARÍA'),
      );

      expect(result.totalItems, 1);
      expect(result.items.single.nombre, 'María');
    });

    test('coincide por apellido de forma parcial', () {
      final result = queryPropietarios(
        propietarios: propietarios,
        query: const PropietariosQuery(search: 'rez'),
      );

      expect(result.totalItems, 1);
      expect(result.items.single.apellido, 'Pérez');
    });

    test('coincide por DNI de forma parcial', () {
      final result = queryPropietarios(
        propietarios: propietarios,
        query: const PropietariosQuery(search: '8765'),
      );

      expect(result.totalItems, 1);
      expect(result.items.single.dni, '87654321');
    });

    test('ignora búsquedas de menos de 2 caracteres', () {
      final result = queryPropietarios(
        propietarios: propietarios,
        query: const PropietariosQuery(search: 'j'),
      );

      expect(result.totalItems, 3);
    });

    test('devuelve vacío cuando no hay coincidencias', () {
      final result = queryPropietarios(
        propietarios: propietarios,
        query: const PropietariosQuery(search: 'zzz'),
      );

      expect(result.isEmpty, isTrue);
      expect(result.totalItems, 0);
    });
  });

  group('Orden por apellido y luego nombre', () {
    test('ordena por apellido y desempata por nombre', () {
      final propietarios = [
        _propietario(id: '1', nombre: 'Zoe', apellido: 'Bravo'),
        _propietario(id: '2', nombre: 'Ana', apellido: 'Alvarez'),
        _propietario(id: '3', nombre: 'Beto', apellido: 'Bravo'),
      ];

      final result = queryPropietarios(
        propietarios: propietarios,
        query: const PropietariosQuery(),
      );

      expect(
        result.items.map((p) => '${p.apellido} ${p.nombre}'),
        ['Alvarez Ana', 'Bravo Beto', 'Bravo Zoe'],
      );
    });
  });

  group('PropietariosQuery', () {
    test('normalizedSearch recorta y baja a minúsculas', () {
      const query = PropietariosQuery(search: '  PeReZ  ');

      expect(query.normalizedSearch, 'perez');
    });

    test('copyWith cambia solo los campos indicados', () {
      const query = PropietariosQuery(search: 'ana', page: 2);

      final updated = query.copyWith(page: 3);

      expect(updated.search, 'ana');
      expect(updated.page, 3);
      expect(updated.showInactive, isFalse);
    });
  });
}
