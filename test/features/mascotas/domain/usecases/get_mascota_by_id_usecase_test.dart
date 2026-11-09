import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/mascota_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/get_mascota_by_id_usecase.dart';

class MockMascotasRepository extends Mock implements IMascotasRepository {}

void main() {
  late GetMascotaByIdUseCase useCase;
  late MockMascotasRepository mockRepository;

  setUp(() {
    mockRepository = MockMascotasRepository();
    useCase = GetMascotaByIdUseCase(mockRepository);
  });

  group('GetMascotaByIdUseCase', () {
    const testId = 'test-id-123';
    final testMascota = Mascota(
      id: testId,
      nombre: 'Firulais',
      especie: Especie.perro,
      sexo: Sexo.macho,
      propietarioId: 'propietario-1',
      fechaAlta: DateTime(2024, 1, 1),
    );

    test('retorna Mascota cuando existe el ID', () async {
      // Arrange
      when(() => mockRepository.getById(testId))
          .thenAnswer((_) async => testMascota);

      // Act
      final result = await useCase.call(testId);

      // Assert
      expect(result, equals(testMascota));
      verify(() => mockRepository.getById(testId)).called(1);
    });

    test('retorna null cuando no existe el ID', () async {
      // Arrange
      const nonExistentId = 'non-existent-id';
      when(() => mockRepository.getById(nonExistentId))
          .thenAnswer((_) async => null);

      // Act
      final result = await useCase.call(nonExistentId);

      // Assert
      expect(result, isNull);
      verify(() => mockRepository.getById(nonExistentId)).called(1);
    });

    test('lanza MascotaValidationException cuando el id está vacío', () async {
      await expectLater(
        useCase.call('   '),
        throwsA(
          isA<MascotaValidationException>()
              .having((e) => e.field, 'field', 'id'),
        ),
      );
      verifyNever(() => mockRepository.getById('   '));
    });
  });
}
