import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/listar_usuarios_usecase.dart';

import '../../../../helpers/usuarios_test_helpers.dart';

void main() {
  late FakeUsuariosRepository repository;
  late ListarUsuariosUseCase useCase;

  setUp(() {
    repository = FakeUsuariosRepository(
      usuarios: [
        buildUsuario(id: '1', nombre: 'Ana Admin', email: 'ana@vet.com'),
        buildUsuario(id: '2', nombre: 'Bruno Vet', email: 'bruno@vet.com'),
      ],
    );
    useCase = ListarUsuariosUseCase(repository);
  });

  group('ListarUsuariosUseCase - REQ-084', () {
    test('sin query devuelve todos los usuarios', () async {
      final resultado = await useCase();

      expect(resultado, hasLength(2));
      expect(resultado.map((u) => u.salt), isNot(contains('')));
      expect(resultado.every((u) => u.passwordHash.isNotEmpty), isTrue);
    });

    test('filtra por nombre', () async {
      final resultado = await useCase(query: 'ana');

      expect(resultado.map((u) => u.id), ['1']);
    });

    test('filtra por email normalizando bǧsqueda', () async {
      final resultado = await useCase(query: '  BRUNO@VET ');

      expect(resultado.map((u) => u.id), ['2']);
    });

    test('query vac��a devuelve todos', () async {
      final resultado = await useCase(query: '   ');

      expect(resultado, hasLength(2));
    });
  });
}
