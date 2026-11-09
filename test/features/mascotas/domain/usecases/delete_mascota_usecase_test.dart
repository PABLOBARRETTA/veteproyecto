import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/mascota_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/delete_mascota_usecase.dart';

class MockMascotasRepository extends Mock implements IMascotasRepository {}

void main() {
  late DeleteMascotaUseCase useCase;
  late MockMascotasRepository repository;

  setUp(() {
    repository = MockMascotasRepository();
    useCase = DeleteMascotaUseCase(repository);
  });

  group('DeleteMascotaUseCase', () {
    test('elimina lógicamente una mascota con id válido', () async {
      const id = 'mascota-1';
      when(() => repository.delete(id)).thenAnswer((_) async => true);

      final result = await useCase.call(id);

      expect(result, isTrue);
      verify(() => repository.delete(id)).called(1);
    });

    test('rechaza id vacío', () async {
      await expectLater(
        useCase.call('   '),
        throwsA(
          isA<MascotaValidationException>()
              .having((e) => e.field, 'field', 'id'),
        ),
      );
      verifyNever(() => repository.delete('   '));
    });
  });
}
