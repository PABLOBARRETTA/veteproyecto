import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/mascotas_query.dart';

Mascota _mascota({
  required String id,
  required String nombre,
  String propietarioId = 'p1',
  bool estado = true,
}) {
  return Mascota(
    id: id,
    nombre: nombre,
    especie: Especie.perro,
    sexo: Sexo.macho,
    propietarioId: propietarioId,
    estado: estado,
    fechaAlta: DateTime(2025, 1, 1),
    fechaBaja: estado ? null : DateTime(2025, 2, 1),
  );
}

Propietario _propietario({
  required String id,
  required String nombre,
  required String apellido,
}) {
  return Propietario(
    id: id,
    nombre: nombre,
    apellido: apellido,
    telefono: '555',
    fechaAlta: DateTime(2024, 1, 1),
  );
}

List<Mascota> _many(int count, {String propietarioId = 'p1'}) {
  return List.generate(
    count,
    (i) => _mascota(
      id: 'id-$i',
      nombre: 'Mascota ${i.toString().padLeft(2, '0')}',
      propietarioId: propietarioId,
    ),
  );
}

void main() {
  group('REQ-007 — paginación', () {
    test('primera página excluye inactivas y devuelve el tamaño por defecto',
        () {
      final mascotas = [
        ..._many(25),
        _mascota(id: 'inactiva', nombre: 'Zeta', estado: false),
      ];

      final result = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(),
      );

      expect(result.totalItems, 25);
      expect(result.items, hasLength(20));
      expect(result.totalPages, 2);
      expect(result.page, 1);
      expect(result.items.first.nombre, 'Mascota 00');
      expect(result.items.last.nombre, 'Mascota 19');
      expect(result.hasPreviousPage, isFalse);
      expect(result.hasNextPage, isTrue);
      expect(result.firstItemNumber, 1);
      expect(result.lastItemNumber, 20);
    });

    test('la última página devuelve el remanente y no tiene siguiente', () {
      final result = queryMascotas(
        mascotas: _many(25),
        query: const MascotasQuery(page: 2),
      );

      expect(result.items, hasLength(5));
      expect(result.items.first.nombre, 'Mascota 20');
      expect(result.items.last.nombre, 'Mascota 24');
      expect(result.page, 2);
      expect(result.hasNextPage, isFalse);
      expect(result.hasPreviousPage, isTrue);
      expect(result.firstItemNumber, 21);
      expect(result.lastItemNumber, 25);
    });

    test('clampea páginas fuera de rango', () {
      final high = queryMascotas(
        mascotas: _many(25),
        query: const MascotasQuery(page: 99),
      );
      final low = queryMascotas(
        mascotas: _many(25),
        query: const MascotasQuery(page: 0),
      );

      expect(high.page, 2);
      expect(high.items, hasLength(5));
      expect(low.page, 1);
      expect(low.items, hasLength(20));
    });

    test('una lista vacía produce un resultado vacío coherente', () {
      final result = queryMascotas(
        mascotas: const [],
        query: const MascotasQuery(),
      );

      expect(result.isEmpty, isTrue);
      expect(result.totalItems, 0);
      expect(result.totalPages, 0);
      expect(result.page, 1);
      expect(result.items, isEmpty);
      expect(result.firstItemNumber, 0);
      expect(result.lastItemNumber, 0);
    });
  });

  group('REQ-008 — filtro por propietario y toggle de inactivas', () {
    test('filtra por propietarioId', () {
      final mascotas = [
        _mascota(id: 'a', nombre: 'Alfa', propietarioId: 'p1'),
        _mascota(id: 'b', nombre: 'Beta', propietarioId: 'p1'),
        _mascota(id: 'c', nombre: 'Gamma', propietarioId: 'p2'),
      ];

      final result = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(propietarioId: 'p1'),
      );

      expect(result.totalItems, 2);
      expect(result.items.map((m) => m.id), ['a', 'b']);
    });

    test('incluye inactivas solo cuando showInactive es true', () {
      final mascotas = [
        _mascota(id: 'a', nombre: 'Alfa'),
        _mascota(id: 'b', nombre: 'Beta'),
        _mascota(id: 'c', nombre: 'Baja', estado: false),
      ];

      final onlyActive = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(),
      );
      final withInactive = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(showInactive: true),
      );

      expect(onlyActive.totalItems, 2);
      expect(withInactive.totalItems, 3);
      expect(withInactive.items.map((m) => m.id), contains('c'));
    });

    test('mantiene la paginación al aplicar filtro por propietario', () {
      final mascotas = [
        ..._many(25, propietarioId: 'p1'),
        ..._many(5, propietarioId: 'p2'),
      ];

      final result = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(
          propietarioId: 'p1',
          page: 2,
          pageSize: 10,
        ),
      );

      expect(result.totalItems, 25);
      expect(result.totalPages, 3);
      expect(result.page, 2);
      expect(result.items, hasLength(10));
    });
  });

  group('REQ-010 — búsqueda por nombre', () {
    final mascotas = [
      _mascota(id: 'id-max', nombre: 'Max'),
      _mascota(id: 'id-maximus', nombre: 'Maximus'),
      _mascota(id: 'id-maxine', nombre: 'maxine'),
      _mascota(id: 'id-luna', nombre: 'Luna'),
      _mascota(id: 'id-manchas', nombre: 'Manchas'),
    ];

    test('coincide parcialmente sin distinguir mayúsculas', () {
      final result = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(search: 'MAX'),
      );

      expect(result.totalItems, 3);
      expect(
        result.items.map((m) => m.nombre),
        containsAll(['Max', 'Maximus', 'maxine']),
      );
    });

    test('ignora búsquedas de menos de 2 caracteres', () {
      final result = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(search: 'm'),
      );

      expect(result.totalItems, 5);
    });

    test('devuelve vacío cuando no hay coincidencias', () {
      final result = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(search: 'zzz'),
      );

      expect(result.isEmpty, isTrue);
      expect(result.totalItems, 0);
    });
  });

  group('REQ-011 — búsqueda por ID', () {
    final mascotas = [
      _mascota(id: 'abc-123', nombre: 'Rex'),
      _mascota(id: 'abc-456', nombre: 'Luna'),
      _mascota(id: 'xyz-999', nombre: 'Milo'),
    ];

    test('coincidencia exacta expone exactIdMatch', () {
      final result = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(search: 'abc-123'),
      );

      expect(result.totalItems, 1);
      expect(result.exactIdMatch?.id, 'abc-123');
      expect(result.exactIdMatch?.nombre, 'Rex');
    });

    test('coincidencia por prefijo sin exactIdMatch', () {
      final result = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(search: 'abc'),
      );

      expect(result.totalItems, 2);
      expect(result.exactIdMatch, isNull);
    });

    test('la búsqueda por ID no distingue mayúsculas', () {
      final result = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(search: 'ABC-123'),
      );

      expect(result.totalItems, 1);
      expect(result.exactIdMatch?.id, 'abc-123');
    });
  });

  group('REQ-012 — búsqueda por propietario', () {
    final propietarios = {
      'p1': _propietario(id: 'p1', nombre: 'Juan', apellido: 'Pérez'),
      'p2': _propietario(id: 'p2', nombre: 'María', apellido: 'López'),
    };
    final mascotas = [
      _mascota(id: 'a', nombre: 'Rex', propietarioId: 'p1'),
      _mascota(id: 'b', nombre: 'Luna', propietarioId: 'p1'),
      _mascota(id: 'c', nombre: 'Milo', propietarioId: 'p2'),
    ];

    test('coincide por apellido del propietario sin distinguir mayúsculas', () {
      final result = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(search: 'pérez'),
        propietariosById: propietarios,
      );

      expect(result.totalItems, 2);
      expect(result.items.map((m) => m.nombre), ['Luna', 'Rex']);
    });

    test('coincide por nombre del propietario', () {
      final result = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(search: 'maría'),
        propietariosById: propietarios,
      );

      expect(result.totalItems, 1);
      expect(result.items.single.nombre, 'Milo');
    });

    test('combina filtro de propietario y búsqueda con lógica AND', () {
      final result = queryMascotas(
        mascotas: mascotas,
        query: const MascotasQuery(
          search: 'lópez',
          propietarioId: 'p1',
        ),
        propietariosById: propietarios,
      );

      expect(result.isEmpty, isTrue);
      expect(result.totalItems, 0);
    });
  });
}
