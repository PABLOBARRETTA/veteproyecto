import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/propietario_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/update_propietario_usecase.dart';

class MockPropietariosRepository extends Mock
    implements IPropietariosRepository {}

Propietario _propietario({
  String id = 'prop-1',
  String nombre = 'Juan',
  String apellido = 'Pérez',
  String telefono = '123456',
  String? dni,
  bool estado = true,
  DateTime? fechaAlta,
  DateTime? fechaBaja,
}) {
  return Propietario(
    id: id,
    nombre: nombre,
    apellido: apellido,
    telefono: telefono,
    dni: dni,
    estado: estado,
    fechaAlta: fechaAlta ?? DateTime(2024, 1, 1),
    fechaBaja: fechaBaja,
  );
}

void main() {
  late UpdatePropietarioUseCase useCase;
  late MockPropietariosRepository repository;

  setUp(() {
    repository = MockPropietariosRepository();
    useCase = UpdatePropietarioUseCase(repository);
  });

  group('UpdatePropietarioUseCase', () {
    test('actualiza cuando el propietario existe y los datos son válidos',
        () async {
      final propietario = _propietario(nombre: 'Juan Carlos');
      when(() => repository.getById(propietario.id))
          .thenAnswer((_) async => _propietario());
      when(() => repository.update(propietario))
          .thenAnswer((_) async => propietario);

      final result = await useCase.call(propietario);

      expect(result.nombre, 'Juan Carlos');
      verify(() => repository.update(propietario)).called(1);
    });

    test('rechaza id vacío', () async {
      final propietario = _propietario(id: '   ');

      await expectLater(
        useCase.call(propietario),
        throwsA(
          isA<PropietarioValidationException>()
              .having((e) => e.field, 'field', 'id'),
        ),
      );
      verifyNever(() => repository.getById(propietario.id));
      verifyNever(() => repository.update(propietario));
    });

    test('rechaza datos inválidos antes de consultar el repositorio',
        () async {
      final propietario = _propietario(nombre: '');

      await expectLater(
        useCase.call(propietario),
        throwsA(
          isA<PropietarioValidationException>()
              .having((e) => e.field, 'field', 'nombre'),
        ),
      );
      verifyNever(() => repository.getById(propietario.id));
      verifyNever(() => repository.update(propietario));
    });

    test('rechaza propietario inexistente', () async {
      final propietario = _propietario();
      when(() => repository.getById(propietario.id))
          .thenAnswer((_) async => null);

      await expectLater(
        useCase.call(propietario),
        throwsA(
          isA<PropietarioValidationException>()
              .having((e) => e.field, 'field', 'id')
              .having((e) => e.message, 'message', 'Propietario no encontrado'),
        ),
      );
      verifyNever(() => repository.update(propietario));
    });

    test('rechaza cambio de fechaAlta', () async {
      final existing = _propietario(fechaAlta: DateTime(2024, 1, 1));
      final updated = _propietario(fechaAlta: DateTime(2024, 2, 1));
      when(() => repository.getById(updated.id))
          .thenAnswer((_) async => existing);

      await expectLater(
        useCase.call(updated),
        throwsA(
          isA<PropietarioValidationException>()
              .having((e) => e.field, 'field', 'fechaAlta'),
        ),
      );
      verifyNever(() => repository.update(updated));
    });

    test('rechaza cambio de estado (la baja/reactivación tiene su use case)',
        () async {
      final existing = _propietario(estado: true);
      final updated = _propietario(estado: false);
      when(() => repository.getById(updated.id))
          .thenAnswer((_) async => existing);

      await expectLater(
        useCase.call(updated),
        throwsA(
          isA<PropietarioValidationException>()
              .having((e) => e.field, 'field', 'estado'),
        ),
      );
      verifyNever(() => repository.update(updated));
    });
  });
}
