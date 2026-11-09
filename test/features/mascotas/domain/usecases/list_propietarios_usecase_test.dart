import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/list_propietarios_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/propietarios_query.dart';

class MockPropietariosRepository extends Mock
    implements IPropietariosRepository {}

Propietario _propietario({
  required String id,
  required String nombre,
  required String apellido,
  bool estado = true,
}) {
  return Propietario(
    id: id,
    nombre: nombre,
    apellido: apellido,
    telefono: '555',
    estado: estado,
    fechaAlta: DateTime(2025, 1, 1),
    fechaBaja: estado ? null : DateTime(2025, 2, 1),
  );
}

void main() {
  late ListPropietariosUseCase useCase;
  late MockPropietariosRepository repository;

  setUp(() {
    repository = MockPropietariosRepository();
    useCase = ListPropietariosUseCase(repository);
  });

  group('ListPropietariosUseCase', () {
    test('usa getAll cuando showInactive es false', () async {
      when(() => repository.getAll()).thenAnswer(
        (_) async => [
          _propietario(id: 'a', nombre: 'Ana', apellido: 'Alvarez'),
        ],
      );

      final result = await useCase.call(const PropietariosQuery());

      expect(result.totalItems, 1);
      expect(result.items.single.nombre, 'Ana');
      verify(() => repository.getAll()).called(1);
      verifyNever(() => repository.getAllIncludingInactive());
    });

    test('usa getAllIncludingInactive cuando showInactive es true', () async {
      when(() => repository.getAllIncludingInactive()).thenAnswer(
        (_) async => [
          _propietario(id: 'a', nombre: 'Ana', apellido: 'Alvarez'),
          _propietario(
            id: 'b',
            nombre: 'Beto',
            apellido: 'Bravo',
            estado: false,
          ),
        ],
      );

      final result = await useCase.call(
        const PropietariosQuery(showInactive: true),
      );

      expect(result.totalItems, 2);
      expect(result.items.map((p) => p.id), ['a', 'b']);
      verify(() => repository.getAllIncludingInactive()).called(1);
      verifyNever(() => repository.getAll());
    });

    test('aplica búsqueda y paginación sobre el resultado', () async {
      when(() => repository.getAll()).thenAnswer(
        (_) async => [
          _propietario(id: 'a', nombre: 'Juan', apellido: 'Pérez'),
          _propietario(id: 'b', nombre: 'María', apellido: 'López'),
          _propietario(id: 'c', nombre: 'Pedro', apellido: 'Gómez'),
        ],
      );

      final result = await useCase.call(
        const PropietariosQuery(search: 'o', page: 1, pageSize: 1),
      );

      expect(result.totalItems, 3);
      expect(result.items, hasLength(1));
      expect(result.items.single.apellido, 'Gómez');
      expect(result.totalPages, 3);
    });

    test('clampea la página fuera de rango', () async {
      when(() => repository.getAll()).thenAnswer(
        (_) async => [
          _propietario(id: 'a', nombre: 'Ana', apellido: 'Alvarez'),
          _propietario(id: 'b', nombre: 'Beto', apellido: 'Bravo'),
        ],
      );

      final result = await useCase.call(
        const PropietariosQuery(page: 99, pageSize: 1),
      );

      expect(result.page, 2);
      expect(result.items.single.apellido, 'Bravo');
    });
  });
}
