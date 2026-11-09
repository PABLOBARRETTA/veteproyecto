import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/search_mascotas_usecase.dart';

class MockMascotasRepository extends Mock implements IMascotasRepository {}

void main() {
  late SearchMascotasUseCase useCase;
  late MockMascotasRepository repository;

  setUp(() {
    repository = MockMascotasRepository();
    useCase = SearchMascotasUseCase(repository);
  });

  group('SearchMascotasUseCase', () {
    test('normaliza la consulta eliminando espacios', () async {
      when(() => repository.searchByNombre('max'))
          .thenAnswer((_) async => <Mascota>[]);

      await useCase.call('  max  ');

      verify(() => repository.searchByNombre('max')).called(1);
    });
  });
}
