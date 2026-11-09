import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/propietario_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_propietarios_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/reactivate_propietario_usecase.dart';

class MockPropietariosRepository extends Mock
    implements IPropietariosRepository {}

void main() {
  late ReactivatePropietarioUseCase useCase;
  late MockPropietariosRepository repository;

  setUp(() {
    repository = MockPropietariosRepository();
    useCase = ReactivatePropietarioUseCase(repository);
  });

  group('ReactivatePropietarioUseCase', () {
    test('reactiva un propietario con id válido (REQ-004)', () async {
      const id = 'prop-1';
      when(() => repository.reactivate(id)).thenAnswer((_) async => true);

      final result = await useCase.call(id);

      expect(result, isTrue);
      verify(() => repository.reactivate(id)).called(1);
    });

    test('retorna false cuando el propietario no existe (REQ-004)', () async {
      const id = 'prop-inexistente';
      when(() => repository.reactivate(id)).thenAnswer((_) async => false);

      final result = await useCase.call(id);

      expect(result, isFalse);
      verify(() => repository.reactivate(id)).called(1);
    });

    test('rechaza id vacío', () async {
      await expectLater(
        useCase.call('   '),
        throwsA(
          isA<PropietarioValidationException>()
              .having((e) => e.field, 'field', 'id'),
        ),
      );
      verifyNever(() => repository.reactivate('   '));
    });
  });
}
