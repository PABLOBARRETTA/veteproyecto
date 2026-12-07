import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/infrastructure/repositories/mascotas_repository_supabase_impl.dart';

import '../../../../helpers/supabase_test_helpers.dart';

void main() {
  late FakePostgrestBackend backend;
  late MascotasRepositorySupabaseImpl repository;

  Mascota mascota(String id, String nombre,
          {Especie especie = Especie.perro, bool estado = true}) =>
      Mascota(
        id: id,
        nombre: nombre,
        especie: especie,
        sexo: Sexo.macho,
        propietarioId: 'p1',
        estado: estado,
        fechaAlta: DateTime(2025, 1, 1),
      );

  setUp(() {
    backend = FakePostgrestBackend('mascotas');
    repository = MascotasRepositorySupabaseImpl(supabase: backend.client);
  });

  test('create/getById/update persisten columnas snake_case', () async {
    final original = mascota('m1', 'Rex');
    await repository.create(original);

    expect(backend.rows, hasLength(1));
    expect(backend.rows.single['propietario_id'], 'p1');
    expect(backend.rows.single['especie'], 'perro');
    expect(backend.rows.single['fecha_alta'], DateTime(2025, 1, 1).toIso8601String());

    final guardada = await repository.getById('m1');
    expect(guardada, isNotNull);
    expect(guardada!.nombre, 'Rex');
    expect(guardada.estado, isTrue);

    await repository.update(original.copyWith(nombre: 'Rexito'));
    expect((await repository.getById('m1'))!.nombre, 'Rexito');
    expect(await repository.getById('no-existe'), isNull);
  });

  test('baja lógica y reactivación devuelven false si no existe', () async {
    await repository.create(mascota('m1', 'Rex'));

    expect(await repository.delete('m1'), isTrue);
    final baja = (await repository.getById('m1'))!;
    expect(baja.estado, isFalse);
    expect(baja.fechaBaja, isNotNull);
    expect(await repository.delete('no-existe'), isFalse);

    expect(await repository.reactivate('m1'), isTrue);
    final activa = (await repository.getById('m1'))!;
    expect(activa.estado, isTrue);
    expect(activa.fechaBaja, isNull);
    expect(await repository.reactivate('no-existe'), isFalse);
  });

  test('getAll ordena por nombre y getByPropietarioId incluye inactivas',
      () async {
    await repository.create(mascota('m1', 'Zoe', especie: Especie.gato));
    await repository.create(mascota('m2', 'Ana'));
    await repository.create(mascota('m3', 'Beto', estado: false));

    expect((await repository.getAll()).map((m) => m.id), ['m2', 'm1']);
    expect((await repository.getAllIncludingInactive()).map((m) => m.id),
        ['m2', 'm3', 'm1']);
    expect(await repository.count(), 2);
    expect((await repository.searchByNombre('zoe')).single.id, 'm1');
    expect((await repository.filterByEspecie(Especie.gato)).single.id, 'm1');
    expect(await repository.getByPropietario('p1'), hasLength(2));
    expect(await repository.getByPropietarioId('p1'), hasLength(3));
  });
}
