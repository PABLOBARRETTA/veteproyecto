import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/mascota_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/create_mascota_usecase.dart';

class MockMascotasRepository extends Mock implements IMascotasRepository {}

class MockPropietariosRepository extends Mock
    implements IPropietariosRepository {}

void main() {
  late CreateMascotaUseCase useCase;
  late MockMascotasRepository repository;
  late MockPropietariosRepository propietariosRepository;

  setUp(() {
    repository = MockMascotasRepository();
    propietariosRepository = MockPropietariosRepository();
    useCase = CreateMascotaUseCase(repository, propietariosRepository);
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
    String nombre = 'Firulais',
    String propietarioId = 'prop-1',
    double? peso,
    DateTime? fechaNacimiento,
  }) {
    return Mascota(
      id: 'mascota-1',
      nombre: nombre,
      especie: Especie.perro,
      sexo: Sexo.macho,
      propietarioId: propietarioId,
      peso: peso,
      fechaNacimiento: fechaNacimiento,
      fechaAlta: DateTime(2024, 1, 1),
    );
  }

  group('CreateMascotaUseCase', () {
    test('crea la mascota cuando los datos son válidos', () async {
      final mascota = buildMascota(peso: 12.5);
      when(() => propietariosRepository.getById('prop-1'))
          .thenAnswer((_) async => buildPropietario());
      when(() => repository.create(mascota))
          .thenAnswer((_) async => mascota);

      final result = await useCase.call(mascota);

      expect(result, equals(mascota));
      verify(() => repository.create(mascota)).called(1);
    });

    test('rechaza propietario inexistente (REQ-016)', () async {
      final mascota = buildMascota();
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
      verifyNever(() => repository.create(mascota));
    });

    test('rechaza propietario inactivo (REQ-016)', () async {
      final mascota = buildMascota();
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
      verifyNever(() => repository.create(mascota));
    });

    test('rechaza nombre vacío', () async {
      final mascota = buildMascota(nombre: '   ');

      await expectLater(
        useCase.call(mascota),
        throwsA(
          isA<MascotaValidationException>()
              .having((e) => e.field, 'field', 'nombre'),
        ),
      );
      verifyNever(() => repository.create(mascota));
    });

    test('rechaza nombre mayor a 50 caracteres', () async {
      final mascota = buildMascota(nombre: 'a' * 51);

      await expectLater(
        useCase.call(mascota),
        throwsA(isA<MascotaValidationException>()),
      );
      verifyNever(() => repository.create(mascota));
    });

    test('rechaza propietarioId vacío', () async {
      final mascota = buildMascota(propietarioId: '  ');

      await expectLater(
        useCase.call(mascota),
        throwsA(
          isA<MascotaValidationException>()
              .having((e) => e.field, 'field', 'propietarioId'),
        ),
      );
      verifyNever(() => repository.create(mascota));
    });

    test('rechaza peso no positivo', () async {
      final mascota = buildMascota(peso: 0);

      await expectLater(
        useCase.call(mascota),
        throwsA(
          isA<MascotaValidationException>()
              .having((e) => e.field, 'field', 'peso'),
        ),
      );
      verifyNever(() => repository.create(mascota));
    });

    test('rechaza peso mayor a 999.99', () async {
      final mascota = buildMascota(peso: 1000);

      await expectLater(
        useCase.call(mascota),
        throwsA(isA<MascotaValidationException>()),
      );
      verifyNever(() => repository.create(mascota));
    });

    test('rechaza peso con más de 2 decimales', () async {
      final mascota = buildMascota(peso: 12.345);

      await expectLater(
        useCase.call(mascota),
        throwsA(isA<MascotaValidationException>()),
      );
      verifyNever(() => repository.create(mascota));
    });

    test('rechaza fecha de nacimiento futura', () async {
      final mascota = buildMascota(
        fechaNacimiento: DateTime.now().add(const Duration(days: 1)),
      );

      await expectLater(
        useCase.call(mascota),
        throwsA(
          isA<MascotaValidationException>()
              .having((e) => e.field, 'field', 'fechaNacimiento'),
        ),
      );
      verifyNever(() => repository.create(mascota));
    });

    test('acepta fecha de nacimiento de hoy', () async {
      final hoy = DateTime.now();
      final mascota = buildMascota(
        fechaNacimiento: DateTime(hoy.year, hoy.month, hoy.day),
      );
      when(() => propietariosRepository.getById('prop-1'))
          .thenAnswer((_) async => buildPropietario());
      when(() => repository.create(mascota))
          .thenAnswer((_) async => mascota);

      final result = await useCase.call(mascota);

      expect(result, equals(mascota));
    });
  });
}
