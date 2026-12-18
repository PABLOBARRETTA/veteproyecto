import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/infrastructure/repositories/propietarios_repository_supabase_impl.dart';

import '../../../../helpers/supabase_test_helpers.dart';

void main() {
  late FakePostgrestBackend backend;
  late PropietariosRepositorySupabaseImpl repository;

  Propietario propietario(String id, String nombre, String apellido,
          {bool estado = true}) =>
      Propietario(
        id: id,
        nombre: nombre,
        apellido: apellido,
        dni: '12345678',
        telefono: '123456789',
        estado: estado,
        fechaAlta: DateTime(2024, 1, 1),
      );

  setUp(() {
    backend = FakePostgrestBackend('propietarios');
    repository =
        PropietariosRepositorySupabaseImpl(supabase: backend.client);
  });

  test('create/getById/update persisten nombre y apellido separados', () async {
    final original = propietario('p1', 'Ana', 'Pérez');
    await repository.create(original);

    expect(backend.rows.single['nombre'], 'Ana');
    expect(backend.rows.single['apellido'], 'Pérez');
    expect((await repository.getById('p1'))!.dni, '12345678');

    await repository.update(original.copyWith(nombre: 'Anita'));
    expect((await repository.getById('p1'))!.nombre, 'Anita');
    expect(await repository.getById('no-existe'), isNull);
  });

  test('mapea cuit y condicion_iva de forma bidireccional', () async {
    final original = propietario('p1', 'Ana', 'Pérez').copyWith(
      cuit: '20123456789',
      condicionIva: CondicionIva.responsableInscripto,
    );

    await repository.create(original);

    expect(backend.rows.single['cuit'], '20123456789');
    expect(backend.rows.single['condicion_iva'], 'responsableInscripto');

    final recuperado = await repository.getById('p1');
    expect(recuperado!.cuit, '20123456789');
    expect(recuperado.condicionIva, CondicionIva.responsableInscripto);
  });

  test('baja lógica, reactivación y búsqueda mantienen la semántica Hive',
      () async {
    await repository.create(propietario('p1', 'Zoe', 'Bravo'));
    await repository.create(propietario('p2', 'Ana', 'Alvarez'));
    await repository.create(
        propietario('p3', 'Beto', 'Castro', estado: false));

    expect((await repository.getAll()).map((p) => p.id), ['p2', 'p1']);
    expect((await repository.getAllIncludingInactive()).map((p) => p.id),
        ['p2', 'p3', 'p1']);
    expect((await repository.searchByNombre('bra')).single.id, 'p1');
    expect(await repository.count(), 2);

    expect(await repository.delete('p1'), isTrue);
    expect((await repository.getById('p1'))!.estado, isFalse);
    expect(await repository.delete('no-existe'), isFalse);
    expect(await repository.reactivate('p1'), isTrue);
    expect((await repository.getById('p1'))!.fechaBaja, isNull);
    expect(await repository.reactivate('no-existe'), isFalse);
  });
}
