import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/infrastructure/repositories/turnos_repository_supabase_impl.dart';

import '../../../../helpers/supabase_test_helpers.dart';

void main() {
  late FakePostgrestBackend backend;
  late TurnosRepositorySupabaseImpl repository;

  Turno turno(String id, DateTime inicio,
          {String veterinarioId = 'v1', String mascotaId = 'm1'}) =>
      Turno(
        id: id,
        mascotaId: mascotaId,
        veterinarioId: veterinarioId,
        fechaHoraInicio: inicio,
        fechaHoraFin: inicio.add(const Duration(hours: 1)),
        estado: TurnoEstado.pendiente,
        motivo: 'Control anual',
        fechaAlta: DateTime(2026, 1, 1),
      );

  setUp(() {
    backend = FakePostgrestBackend('turnos');
    repository = TurnosRepositorySupabaseImpl(supabase: backend.client);
  });

  test('create/getById y filtros por veterinario, mascota y rango', () async {
    final inicio = DateTime(2026, 5, 1, 10);
    final t1 = turno('t1', inicio);
    await repository.create(t1);

    expect(backend.rows.single['mascota_id'], 'm1');
    expect(backend.rows.single['fecha_hora_inicio'], inicio.toIso8601String());
    expect(backend.rows.single['estado'], 'pendiente');

    final guardado = await repository.getById('t1');
    expect(guardado, isNotNull);
    expect(guardado!.estado, TurnoEstado.pendiente);
    expect(guardado.motivo, 'Control anual');
    expect(await repository.getById('no-existe'), isNull);

    expect(await repository.getTurnosByVeterinario('v1'), hasLength(1));
    expect(await repository.getTurnosByVeterinario('otro'), isEmpty);
    expect(await repository.getTurnosByMascotaId('m1'), hasLength(1));
    expect(
      await repository.getTurnosByRangoFecha(
        DateTime(2026, 5, 1, 9),
        DateTime(2026, 5, 1, 10, 30),
      ),
      hasLength(1),
    );
    expect(
      await repository.getTurnosByRangoFecha(
        DateTime(2026, 5, 1, 11),
        DateTime(2026, 5, 1, 12),
      ),
      isEmpty,
    );
  });

  test('rechaza solapamiento, tolera turnos contiguos e ignora el propio id',
      () async {
    final base = DateTime(2026, 5, 1, 10);
    await repository.create(turno('t1', base));

    await expectLater(
      repository.create(turno('t2', base.add(const Duration(minutes: 30)))),
      throwsA(isA<TurnoOverlapException>()),
    );
    expect(backend.rows, hasLength(1));

    final contiguo = turno('t3', DateTime(2026, 5, 1, 11));
    await repository.create(contiguo);
    expect(backend.rows, hasLength(2));

    await repository.update(contiguo);
    await expectLater(
      repository.update(turno('t3', base.add(const Duration(minutes: 30)))),
      throwsA(isA<TurnoOverlapException>()),
    );
  });

  test('un turno cancelado no bloquea otro turno', () async {
    await repository.create(turno('t1', DateTime(2026, 5, 1, 10)));
    backend.rows.first['estado'] = 'cancelado';

    await repository.create(turno('t2', DateTime(2026, 5, 1, 10)));

    expect(backend.rows, hasLength(2));
    expect(
      (await repository.getById('t2'))!.estado,
      TurnoEstado.pendiente,
    );
  });
}
