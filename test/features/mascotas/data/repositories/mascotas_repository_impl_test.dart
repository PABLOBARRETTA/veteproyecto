import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/mascotas/data/datasources/mascotas_dao.dart';
import 'package:veteproyecto/features/mascotas/data/models/mascotas_table.dart';
import 'package:veteproyecto/features/mascotas/data/repositories/mascotas_repository_impl.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';

class MockMascotasDao extends Mock implements MascotasDao {}

MascotaCollection _collection({
  required String id,
  required String nombre,
  bool estado = true,
}) {
  return MascotaCollection(
    id: id,
    nombre: nombre,
    especie: Especie.perro,
    sexo: Sexo.macho,
    propietarioId: 'p1',
    estado: estado,
    fechaBaja: estado ? null : DateTime(2024, 1, 1),
  );
}

void main() {
  late MockMascotasDao dao;
  late MascotasRepositoryImpl repository;

  setUp(() {
    dao = MockMascotasDao();
    repository = MascotasRepositoryImpl(dao);
  });

  group('MascotasRepositoryImpl - getAllIncludingInactive', () {
    test('mapea activas e inactivas del DAO a entidades de dominio', () async {
      when(() => dao.getAllMascotas()).thenAnswer(
        (_) async => [
          _collection(id: '1', nombre: 'Alfa'),
          _collection(id: '2', nombre: 'Baja', estado: false),
        ],
      );

      final result = await repository.getAllIncludingInactive();

      expect(result, hasLength(2));
      expect(result.map((m) => m.nombre).toList(), ['Alfa', 'Baja']);
      expect(result.firstWhere((m) => m.id == '2').estado, isFalse);
      verify(() => dao.getAllMascotas()).called(1);
    });

    test('devuelve lista vacía cuando el DAO no tiene registros', () async {
      when(() => dao.getAllMascotas()).thenAnswer((_) async => []);

      final result = await repository.getAllIncludingInactive();

      expect(result, isEmpty);
    });
  });
}
