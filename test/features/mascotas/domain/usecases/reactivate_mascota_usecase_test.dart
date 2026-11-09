import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/mascota_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/reactivate_mascota_usecase.dart';

class MockMascotasRepository extends Mock implements IMascotasRepository {}

void main() {
  late ReactivateMascotaUseCase useCase;
  late MockMascotasRepository repository;

  setUp(() {
    repository = MockMascotasRepository();
    useCase = ReactivateMascotaUseCase(repository);
  });

  group('ReactivateMascotaUseCase', () {
    test('reactiva una mascota con id válido (REQ-009)', () async {
      const id = 'mascota-1';
      when(() => repository.reactivate(id)).thenAnswer((_) async => true);

      final result = await useCase.call(id);

      expect(result, isTrue);
      verify(() => repository.reactivate(id)).called(1);
    });

    test('retorna false cuando la mascota no existe (REQ-009)', () async {
      const id = 'mascota-inexistente';
      when(() => repository.reactivate(id)).thenAnswer((_) async => false);

      final result = await useCase.call(id);

      expect(result, isFalse);
      verify(() => repository.reactivate(id)).called(1);
    });

    test('rechaza id vacío', () async {
      await expectLater(
        useCase.call('   '),
        throwsA(
          isA<MascotaValidationException>()
              .having((e) => e.field, 'field', 'id'),
        ),
      );
      verifyNever(() => repository.reactivate('   '));
    });
  });
}
