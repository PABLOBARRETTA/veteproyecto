import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/mascotas/data/datasources/propietarios_dao.dart';
import 'package:veteproyecto/features/mascotas/data/models/propietarios_table.dart';
import 'package:veteproyecto/features/mascotas/data/repositories/propietarios_repository_impl.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';

class MockPropietariosDao extends Mock implements PropietariosDao {}

Propietario _entity({
  required String id,
  String nombre = 'Juan',
  String apellido = 'Pérez',
  bool estado = true,
}) {
  return Propietario(
    id: id,
    nombre: nombre,
    apellido: apellido,
    telefono: '123456789',
    estado: estado,
    fechaAlta: DateTime(2024, 1, 1),
    fechaBaja: estado ? null : DateTime(2024, 6, 1),
  );
}

void main() {
  late MockPropietariosDao dao;
  late PropietariosRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(
      PropietarioCollection(nombre: 'x', apellido: 'y', telefono: '1'),
    );
  });

  setUp(() {
    dao = MockPropietariosDao();
    repository = PropietariosRepositoryImpl(dao);
  });

  group('PropietariosRepositoryImpl - getAllIncludingInactive', () {
    test('mapea activos e inactivos del DAO a entidades de dominio', () async {
      when(() => dao.getAllPropietarios()).thenAnswer(
        (_) async => [
          PropietarioCollection(
            id: '1',
            nombre: 'Alfa',
            apellido: 'Pérez',
            telefono: '1',
            estado: true,
            fechaAlta: DateTime(2024, 1, 1),
          ),
          PropietarioCollection(
            id: '2',
            nombre: 'Baja',
            apellido: 'López',
            telefono: '2',
            estado: false,
            fechaBaja: DateTime(2024, 6, 1),
            fechaAlta: DateTime(2024, 1, 1),
          ),
        ],
      );

      final result = await repository.getAllIncludingInactive();

      expect(result, hasLength(2));
      expect(result.map((p) => p.nombre).toList(), ['Alfa', 'Baja']);
      expect(result.firstWhere((p) => p.id == '2').estado, isFalse);
      verify(() => dao.getAllPropietarios()).called(1);
    });

    test('devuelve lista vacía cuando el DAO no tiene registros', () async {
      when(() => dao.getAllPropietarios()).thenAnswer((_) async => []);

      final result = await repository.getAllIncludingInactive();

      expect(result, isEmpty);
    });
  });

  group('PropietariosRepositoryImpl - update', () {
    test('delega al DAO con la colección mapeada y devuelve la entidad',
        () async {
      when(() => dao.insertPropietario(any()))
          .thenAnswer((inv) async => inv.positionalArguments.first);

      final entity = _entity(id: '1', nombre: 'Juan Carlos');
      final result = await repository.update(entity);

      final captured = verify(() => dao.insertPropietario(captureAny()))
          .captured
          .cast<PropietarioCollection>();
      expect(captured, hasLength(1));
      expect(captured.single.id, '1');
      expect(captured.single.nombre, 'Juan Carlos');
      expect(captured.single.apellido, 'Pérez');
      expect(captured.single.telefono, '123456789');
      expect(result.id, '1');
      expect(result.nombre, 'Juan Carlos');
    });

    test('mapea opcionales nulos, estado y fechas de la entidad', () async {
      when(() => dao.insertPropietario(any()))
          .thenAnswer((inv) async => inv.positionalArguments.first);

      final fechaAlta = DateTime(2023, 5, 10);
      final fechaBaja = DateTime(2024, 6, 1);
      final entity = _entity(id: '9', nombre: 'Ana', apellido: 'Díaz')
          .copyWith(clearDni: true, clearEmail: true, clearDireccion: true)
          .copyWith(estado: false, fechaBaja: fechaBaja, fechaAlta: fechaAlta);

      await repository.update(entity);

      final captured = verify(() => dao.insertPropietario(captureAny()))
          .captured
          .cast<PropietarioCollection>();
      expect(captured.single.dni, isNull);
      expect(captured.single.email, isNull);
      expect(captured.single.direccion, isNull);
      expect(captured.single.estado, isFalse);
      expect(captured.single.fechaAlta, fechaAlta);
      expect(captured.single.fechaBaja, fechaBaja);
    });
  });

  group('PropietariosRepositoryImpl - reactivate', () {
    test('delega la reactivación al DAO', () async {
      when(() => dao.reactivatePropietario('1')).thenAnswer((_) async => true);

      final result = await repository.reactivate('1');

      expect(result, isTrue);
      verify(() => dao.reactivatePropietario('1')).called(1);
    });

    test('propaga false cuando el DAO no encuentra el propietario', () async {
      when(() => dao.reactivatePropietario('x'))
          .thenAnswer((_) async => false);

      final result = await repository.reactivate('x');

      expect(result, isFalse);
    });
  });
}
