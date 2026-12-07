import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/infrastructure/repositories/veterinarios_repository_supabase_impl.dart';

import '../../../../helpers/supabase_test_helpers.dart';

void main() {
  late FakePostgrestBackend backend;
  late VeterinariosRepositorySupabaseImpl repository;

  setUp(() {
    backend = FakePostgrestBackend('veterinarios');
    repository = VeterinariosRepositorySupabaseImpl(supabase: backend.client);
  });

  test('create/getById/update persisten matricula, contacto y usuarioId',
      () async {
    final veterinario = Veterinario.create(
      nombre: 'Dra. Ana',
      matricula: 'M-123',
      telefono: '123456789',
      email: 'ana@vet.com',
      usuarioId: 'u1',
    );
    await repository.create(veterinario);

    expect(backend.rows.single['matricula'], 'M-123');
    expect(backend.rows.single['usuario_id'], 'u1');
    expect((await repository.getById(veterinario.id))!.nombre, 'Dra. Ana');

    await repository.update(veterinario.copyWith(especialidad: 'Clínica'));
    expect((await repository.getById(veterinario.id))!.especialidad, 'Clínica');
    expect(await repository.getById('no-existe'), isNull);
  });

  test('getAll filtra inactivos y deactivate aplica baja lógica', () async {
    final activo = Veterinario.create(nombre: 'Dr. Juan');
    final inactivo = Veterinario.create(nombre: 'Dra. María');
    await repository.create(activo);
    await repository.create(inactivo);

    expect(await repository.getAll(), hasLength(2));
    await repository.deactivate(inactivo.id);

    final dadoDeBaja = (await repository.getById(inactivo.id))!;
    expect(dadoDeBaja.activo, isFalse);
    expect(dadoDeBaja.fechaBaja, isNotNull);
    expect(await repository.getAll(), hasLength(1));
    expect(await repository.getAll(soloActivos: false), hasLength(2));
    expect(() => repository.deactivate('no-existe'),
        throwsA(isA<VeterinarioNotFoundException>()));
  });
}
