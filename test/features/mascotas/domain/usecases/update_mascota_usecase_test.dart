import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/mascota_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/update_mascota_usecase.dart';

class MockMascotasRepository extends Mock implements IMascotasRepository {}

class MockPropietariosRepository extends Mock
    implements IPropietariosRepository {}

void main() {
  late UpdateMascotaUseCase useCase;
  late MockMascotasRepository repository;
  late MockPropietariosRepository propietariosRepository;

  setUp(() {
    repository = MockMascotasRepository();
    propietariosRepository = MockPropietariosRepository();
    useCase = UpdateMascotaUseCase(repository, propietariosRepository);
  });

  Propietario buildPropietario({String id = 'prop-1', bool estado = true}) {
    return Propietario(
      id: id,
      nombre: 'Juan',
      apellido: 'Pérez',
      telefono: '123456',
      estado: estado,
      fechaAlta: DateTime(2024, 1, 1),
    );
  }

  Mascota buildMascota({
    String id = 'mascota-1',
    String nombre = 'Firulais',
    String propietarioId = 'prop-1',
    double? peso = 12.5,
    DateTime? fechaNacimiento,
    DateTime? fechaAlta,
  }) {
    return Mascota(
      id: id,
      nombre: nombre,
      especie: Especie.perro,
      sexo: Sexo.macho,
      propietarioId: propietarioId,
      peso: peso,
      fechaNacimiento: fechaNacimiento,
      fechaAlta: fechaAlta ?? DateTime(2024, 1, 1),
    );
  }

  group('UpdateMascotaUseCase', () {
    test('actualiza cuando la mascota existe y los datos son válidos', () async {
      final mascota = buildMascota();
      when(() => repository.getById(mascota.id))
          .thenAnswer((_) async => mascota);
      when(() => propietariosRepository.getById('prop-1'))
          .thenAnswer((_) async => buildPropietario());
      when(() => repository.update(mascota))
          .thenAnswer((_) async => mascota);

      final result = await useCase.call(mascota);

      expect(result, equals(mascota));
      verify(() => repository.update(mascota)).called(1);
    });

    test('rechaza propietario inexistente al editar (REQ-016)', () async {
      final mascota = buildMascota();
      when(() => repository.getById(mascota.id))
          .thenAnswer((_) async => mascota);
      when(() => propietariosRepository.getById('prop-1'))
          .thenAnswer((_) async => null);

      await expectLater(
        useCase.call(mascota),
        throwsA(
          isA<MascotaValidationException>()
              .having((e) => e.field, 'field', 'propietarioId')
              .having((e) => e.message, 'message', 'Propietario no encontrado'),
        ),
      );
      verifyNever(() => repository.update(mascota));
    });

    test('rechaza propietario inactivo al editar (REQ-016)', () async {
      final mascota = buildMascota();
      when(() => repository.getById(mascota.id))
          .thenAnswer((_) async => mascota);
      when(() => propietariosRepository.getById('prop-1'))
          .thenAnswer((_) async => buildPropietario(estado: false));

      await expectLater(
        useCase.call(mascota),
        throwsA(
          isA<MascotaValidationException>()
              .having((e) => e.field, 'field', 'propietarioId')
              .having(
                (e) => e.message,
                'message',
                'El propietario seleccionado está inactivo',
              ),
        ),
      );
      verifyNever(() => repository.update(mascota));
    });

    test('rechaza id vacío', () async {
      final mascota = buildMascota(id: '  ');

      await expectLater(
        useCase.call(mascota),
        throwsA(
          isA<MascotaValidationException>()
              .having((e) => e.field, 'field', 'id'),
        ),
      );
      verifyNever(() => repository.getById(mascota.id));
      verifyNever(() => repository.update(mascota));
    });

    test('rechaza mascota inexistente', () async {
      final mascota = buildMascota();
      when(() => repository.getById(mascota.id))
          .thenAnswer((_) async => null);

      await expectLater(
        useCase.call(mascota),
        throwsA(isA<MascotaValidationException>()),
      );
      verifyNever(() => repository.update(mascota));
    });

    test('rechaza cambio de propietarioId', () async {
      final existing = buildMascota(propietarioId: 'prop-1');
      final updated = buildMascota(propietarioId: 'prop-2');
      when(() => repository.getById(updated.id))
          .thenAnswer((_) async => existing);

      await expectLater(
        useCase.call(updated),
        throwsA(
          isA<MascotaValidationException>()
              .having((e) => e.field, 'field', 'propietarioId'),
        ),
      );
      verifyNever(() => repository.update(updated));
    });

    test('rechaza cambio de fechaAlta', () async {
      final existing = buildMascota(fechaAlta: DateTime(2024, 1, 1));
      final updated = buildMascota(fechaAlta: DateTime(2024, 2, 1));
      when(() => repository.getById(updated.id))
          .thenAnswer((_) async => existing);

      await expectLater(
        useCase.call(updated),
        throwsA(
          isA<MascotaValidationException>()
              .having((e) => e.field, 'field', 'fechaAlta'),
        ),
      );
      verifyNever(() => repository.update(updated));
    });

    test('rechaza datos inválidos antes de consultar el repositorio', () async {
      final mascota = buildMascota(nombre: '');

      await expectLater(
        useCase.call(mascota),
        throwsA(isA<MascotaValidationException>()),
      );
      verifyNever(() => repository.getById(mascota.id));
      verifyNever(() => repository.update(mascota));
    });
  });
}
