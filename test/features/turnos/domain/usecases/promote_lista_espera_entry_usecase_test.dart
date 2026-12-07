import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_estado.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_lista_espera_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/promote_lista_espera_entry_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart';

/// Fake en memoria de [IListaEsperaRepository], mismo patrón que los fakes
/// de `ITurnosRepository` del resto de sub-ramas de Batch 3.
class _FakeListaEsperaRepository implements IListaEsperaRepository {
  final Map<String, ListaEsperaEntry> _store = {};

  @override
  Future<void> create(ListaEsperaEntry entry) async {
    _store[entry.id] = entry;
  }

  @override
  Future<ListaEsperaEntry?> getById(String id) async => _store[id];

  @override
  Future<void> update(ListaEsperaEntry entry) async {
    _store[entry.id] = entry;
  }

  @override
  Future<List<ListaEsperaEntry>> getCandidatos({String? veterinarioId}) {
    throw UnimplementedError('No usado en estos tests');
  }

  @override
  Future<void> marcarPromovida(String id) async {
    final entry = _store[id];
    if (entry != null) {
      _store[id] = entry.copyWith(estado: ListaEsperaEstado.promovida);
    }
  }

  @override
  Future<void> cancelar(String id) {
    throw UnimplementedError('No usado en estos tests');
  }
}

/// Fake en memoria de [ITurnosRepository], mismo patrón que
/// `reschedule_turno_usecase_test.dart`/`cancel_turno_usecase_test.dart`.
class _FakeTurnosRepository implements ITurnosRepository {
  final Map<String, Turno> _store = {};

  @override
  Future<void> create(Turno turno) async {
    _store[turno.id] = turno;
  }

  @override
  Future<Turno?> getById(String id) async => _store[id];

  @override
  Future<List<Turno>> getTurnosByRangoFecha(DateTime inicio, DateTime fin) async {
    return _store.values
        .where((t) => t.fechaHoraInicio.isBefore(fin) && inicio.isBefore(t.fechaHoraFin))
        .toList();
  }

  @override
  Future<List<Turno>> getTurnosByVeterinario(String veterinarioId) async {
    return _store.values.where((t) => t.veterinarioId == veterinarioId).toList();
  }

  @override
  Future<List<Turno>> getTurnosByMascotaId(String mascotaId) async {
    return _store.values.where((t) => t.mascotaId == mascotaId).toList();
  }

  @override
  Future<void> update(Turno turno) async {
    _store[turno.id] = turno;
  }
}

void main() {
  late _FakeListaEsperaRepository listaEsperaRepository;
  late _FakeTurnosRepository turnosRepository;
  late PromoteListaEsperaEntryUseCase useCase;

  setUp(() {
    listaEsperaRepository = _FakeListaEsperaRepository();
    turnosRepository = _FakeTurnosRepository();
    // ValidateTurnoOverlapUseCase es puro/sin dependencias — se usa la
    // implementación real (mismo criterio que el resto de Batch 3).
    useCase = PromoteListaEsperaEntryUseCase(
      listaEsperaRepository,
      turnosRepository,
      ValidateTurnoOverlapUseCase(),
    );
  });

  final dia = DateTime(2026, 5, 1);

  Future<ListaEsperaEntry> crearEntry({
    String mascotaId = 'm1',
    String? veterinarioId,
    String motivo = 'Control',
  }) async {
    final entry = ListaEsperaEntry.create(
      mascotaId: mascotaId,
      veterinarioId: veterinarioId,
      motivo: motivo,
    );
    await listaEsperaRepository.create(entry);
    return entry;
  }

  group('PromoteListaEsperaEntryUseCase — Esc.7.1 confirmación manual exitosa', () {
    test('crea un Turno Pendiente con los datos correctos y marca la entry promovida', () async {
      final entry = await crearEntry(mascotaId: 'm1', motivo: 'Vacunación');

      final turno = await useCase.call(
        listaEsperaEntryId: entry.id,
        veterinarioId: 'V1',
        fechaHoraInicio: dia.add(const Duration(hours: 10)),
        fechaHoraFin: dia.add(const Duration(hours: 11)),
      );

      expect(turno.mascotaId, 'm1');
      expect(turno.veterinarioId, 'V1');
      expect(turno.motivo, 'Vacunación');
      expect(turno.fechaHoraInicio, dia.add(const Duration(hours: 10)));
      expect(turno.fechaHoraFin, dia.add(const Duration(hours: 11)));

      final persisted = await turnosRepository.getById(turno.id);
      expect(persisted, isNotNull);

      final entryActualizada = await listaEsperaRepository.getById(entry.id);
      expect(entryActualizada!.estado, ListaEsperaEstado.promovida);
    });
  });

  group('PromoteListaEsperaEntryUseCase — Esc.7.2 rechazo por hueco ya ocupado', () {
    test('lanza TurnoOverlapException, no crea turno y la entry sigue esperando', () async {
      final entry = await crearEntry(mascotaId: 'm1');
      // Hueco ocupado entretanto por otro turno activo del mismo veterinario.
      await turnosRepository.create(
        Turno.create(
          mascotaId: 'm2',
          veterinarioId: 'V1',
          fechaHoraInicio: dia.add(const Duration(hours: 10)),
          fechaHoraFin: dia.add(const Duration(hours: 11)),
          motivo: 'Otro turno',
        ),
      );

      expect(
        () => useCase.call(
          listaEsperaEntryId: entry.id,
          veterinarioId: 'V1',
          fechaHoraInicio: dia.add(const Duration(hours: 10, minutes: 30)),
          fechaHoraFin: dia.add(const Duration(hours: 11, minutes: 30)),
        ),
        throwsA(isA<TurnoOverlapException>()),
      );

      final turnosDeV1 = await turnosRepository.getTurnosByVeterinario('V1');
      expect(turnosDeV1, hasLength(1)); // solo el turno preexistente, ninguno nuevo

      final entryActualizada = await listaEsperaRepository.getById(entry.id);
      expect(entryActualizada!.estado, ListaEsperaEstado.esperando);
    });
  });

  group('PromoteListaEsperaEntryUseCase — entry inexistente', () {
    test('lanza ListaEsperaEntryNotFoundException', () async {
      expect(
        () => useCase.call(
          listaEsperaEntryId: 'L-NO-EXISTE',
          veterinarioId: 'V1',
          fechaHoraInicio: dia.add(const Duration(hours: 10)),
          fechaHoraFin: dia.add(const Duration(hours: 11)),
        ),
        throwsA(isA<ListaEsperaEntryNotFoundException>()),
      );
    });
  });

  group('PromoteListaEsperaEntryUseCase — REQ-007 no automatismo', () {
    test('sin invocar el caso de uso, nada cambia: no se crea turno ni se promueve la entry', () async {
      final entry = await crearEntry(mascotaId: 'm1');

      // Deliberadamente NO se invoca useCase.call(...) — el hueco está libre
      // y la entry existe, pero nada ocurre sin la confirmación explícita
      // del operador (no hay listener/stream/trigger automático).
      final entrySinTocar = await listaEsperaRepository.getById(entry.id);
      expect(entrySinTocar!.estado, ListaEsperaEstado.esperando);

      final turnosDeV1 = await turnosRepository.getTurnosByVeterinario('V1');
      expect(turnosDeV1, isEmpty);
    });
  });
}
