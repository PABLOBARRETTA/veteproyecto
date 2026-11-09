import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/list_mascotas_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/mascotas_query.dart';

class MockMascotasRepository extends Mock implements IMascotasRepository {}

class MockPropietariosRepository extends Mock
    implements IPropietariosRepository {}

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

void main() {
  late ListMascotasUseCase useCase;
  late MockMascotasRepository mascotasRepository;
  late MockPropietariosRepository propietariosRepository;

  setUp(() {
    mascotasRepository = MockMascotasRepository();
    propietariosRepository = MockPropietariosRepository();
    useCase = ListMascotasUseCase(
      mascotasRepository,
      propietariosRepository,
    );

    when(() => propietariosRepository.getAll())
        .thenAnswer((_) async => <Propietario>[]);
  });

  group('ListMascotasUseCase', () {
    test('usa getAll cuando showInactive es false', () async {
      when(() => mascotasRepository.getAll()).thenAnswer(
        (_) async => [_mascota(id: 'a', nombre: 'Alfa')],
      );

      final result = await useCase.call(const MascotasQuery());

      expect(result.totalItems, 1);
      expect(result.items.single.nombre, 'Alfa');
      verify(() => mascotasRepository.getAll()).called(1);
      verifyNever(() => mascotasRepository.getAllIncludingInactive());
    });

    test('usa getAllIncludingInactive cuando showInactive es true', () async {
      when(() => mascotasRepository.getAllIncludingInactive()).thenAnswer(
        (_) async => [
          _mascota(id: 'a', nombre: 'Alfa'),
          _mascota(id: 'b', nombre: 'Baja', estado: false),
        ],
      );

      final result = await useCase.call(
        const MascotasQuery(showInactive: true),
      );

      expect(result.totalItems, 2);
      expect(result.items.map((m) => m.id), ['a', 'b']);
      verify(() => mascotasRepository.getAllIncludingInactive()).called(1);
      verifyNever(() => mascotasRepository.getAll());
    });

    test('resuelve búsqueda por propietario con los datos del repositorio',
        () async {
      when(() => mascotasRepository.getAll()).thenAnswer(
        (_) async => [
          _mascota(id: 'a', nombre: 'Rex', propietarioId: 'p1'),
          _mascota(id: 'b', nombre: 'Milo', propietarioId: 'p2'),
        ],
      );
      when(() => propietariosRepository.getAll()).thenAnswer(
        (_) async => [
          _propietario(id: 'p1', nombre: 'Juan', apellido: 'Pérez'),
          _propietario(id: 'p2', nombre: 'María', apellido: 'López'),
        ],
      );

      final result = await useCase.call(
        const MascotasQuery(search: 'pérez'),
      );

      expect(result.totalItems, 1);
      expect(result.items.single.nombre, 'Rex');
      verify(() => propietariosRepository.getAll()).called(1);
    });

    test('aplica paginación sobre el resultado', () async {
      when(() => mascotasRepository.getAll()).thenAnswer(
        (_) async => [
          _mascota(id: 'a', nombre: 'Alfa'),
          _mascota(id: 'b', nombre: 'Beta'),
          _mascota(id: 'c', nombre: 'Gamma'),
        ],
      );

      final result = await useCase.call(
        const MascotasQuery(page: 2, pageSize: 2),
      );

      expect(result.items, hasLength(1));
      expect(result.items.single.nombre, 'Gamma');
      expect(result.totalPages, 2);
    });
  });
}
