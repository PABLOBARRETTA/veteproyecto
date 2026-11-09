import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/create_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/validate_turno_overlap_usecase.dart';

/// Fake en memoria de [ITurnosRepository], mismo patrón que
/// `test/features/turnos/domain/repositories/i_veterinarios_repository_test.dart`.
/// `getTurnosByRangoFecha` replica la fórmula estricta `[inicio, fin)` de
/// ADR-1/REQ-008 para que Esc.1.1 (recuperable vía rango) sea verificable
/// sin depender de Hive.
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

/// Fake en memoria de [IVeterinariosRepository] (mismo patrón que el fake
/// existente de `i_veterinarios_repository_test.dart`, redefinido aquí como
/// `private` para no acoplar este archivo a otro archivo de test).
class _FakeVeterinariosRepository implements IVeterinariosRepository {
  final Map<String, Veterinario> _store = {};

  @override
  Future<void> create(Veterinario veterinario) async {
    _store[veterinario.id] = veterinario;
  }

  @override
  Future<Veterinario?> getById(String id) async => _store[id];

  @override
  Future<List<Veterinario>> getAll({bool soloActivos = true}) async {
    final todos = _store.values.toList();
    if (!soloActivos) return todos;
    return todos.where((v) => v.activo).toList();
  }

  @override
  Future<void> update(Veterinario veterinario) async {
    _store[veterinario.id] = veterinario;
  }

  @override
  Future<void> deactivate(String id) async {
    final v = _store[id];
    if (v == null) return;
    _store[id] = v.copyWith(activo: false, fechaBaja: DateTime.now());
  }
}

/// Fake en memoria de [IMascotasRepository] (enmienda §18.8): solo implementa
/// `getById` + `create`, suficiente para la validación de existencia de
/// `mascotaId` en `CreateTurnoUseCase`; el resto de los métodos no se usan
/// en este test y lanzan `UnimplementedError` si se invocan por error.
class _FakeMascotasRepository implements IMascotasRepository {
  final Map<String, Mascota> _store = {};

  void seed(Mascota mascota) => _store[mascota.id] = mascota;

  @override
  Future<Mascota?> getById(String id) async => _store[id];

  @override
  Future<Mascota> create(Mascota mascota) async {
    _store[mascota.id] = mascota;
    return mascota;
  }

  @override
  Future<List<Mascota>> getAll() => throw UnimplementedError();

  @override
  Future<List<Mascota>> getAllIncludingInactive() => throw UnimplementedError();

  @override
  Future<List<Mascota>> getByPropietario(String propietarioId) => throw UnimplementedError();

  @override
  Future<List<Mascota>> getByPropietarioId(String propietarioId) => throw UnimplementedError();

  @override
  Future<List<Mascota>> searchByNombre(String query) => throw UnimplementedError();

  @override
  Future<List<Mascota>> filterByEspecie(Especie especie) => throw UnimplementedError();

  @override
  Future<Mascota> update(Mascota mascota) => throw UnimplementedError();

  @override
  Future<bool> delete(String id) => throw UnimplementedError();

  @override
  Future<bool> reactivate(String id) => Future.value(true);

  @override
  Future<int> count() => throw UnimplementedError();
}

void main() {
  late _FakeTurnosRepository turnosRepository;
  late _FakeVeterinariosRepository veterinariosRepository;
  late _FakeMascotasRepository mascotasRepository;
  late CreateTurnoUseCase useCase;

  setUp(() {
    turnosRepository = _FakeTurnosRepository();
    veterinariosRepository = _FakeVeterinariosRepository();
    mascotasRepository = _FakeMascotasRepository();
    // ValidateTurnoOverlapUseCase es puro/sin dependencias — se usa la
    // implementación real (igual que TurnosRepositoryImpl en Batch 2, no un
    // fake), ya que fakearlo solo probaría el mock y no el comportamiento
    // de solapamiento exigido por Esc.1.2/1.3.
    useCase = CreateTurnoUseCase(
      turnosRepository,
      veterinariosRepository,
      mascotasRepository,
      ValidateTurnoOverlapUseCase(),
    );
  });

  final dia = DateTime(2026, 5, 1);

  Future<Veterinario> crearVeterinario({bool activo = true}) async {
    final vet = Veterinario.create(nombre: 'Dra. Pérez');
    final v = activo ? vet : vet.copyWith(activo: false);
    await veterinariosRepository.create(v);
    return v;
  }

  Future<Mascota> crearMascota(String id) async {
    final mascota = Mascota(
      id: id,
      nombre: 'Firulais',
      especie: Especie.perro,
      sexo: Sexo.macho,
      propietarioId: 'p1',
      fechaAlta: DateTime.now(),
    );
    mascotasRepository.seed(mascota);
    return mascota;
  }

  group('CreateTurnoUseCase — Esc.1.1 creación exitosa sin conflictos', () {
    test('crea el turno en estado Pendiente y lo persiste con id único', () async {
      final vet = await crearVeterinario();
      await crearMascota('m1');

      final turno = await useCase.call(
        veterinarioId: vet.id,
        mascotaId: 'm1',
        fechaHoraInicio: dia.add(const Duration(hours: 10)),
        fechaHoraFin: dia.add(const Duration(hours: 11)),
        motivo: 'Control',
      );

      expect(turno.estado, TurnoEstado.pendiente);
      expect(turno.id, isNotEmpty);

      final persisted = await turnosRepository.getById(turno.id);
      expect(persisted, isNotNull);
      expect(persisted!.veterinarioId, vet.id);
    });

    test('el turno queda recuperable vía getTurnosByRangoFecha', () async {
      final vet = await crearVeterinario();
      await crearMascota('m1');

      final turno = await useCase.call(
        veterinarioId: vet.id,
        mascotaId: 'm1',
        fechaHoraInicio: dia.add(const Duration(hours: 10)),
        fechaHoraFin: dia.add(const Duration(hours: 11)),
        motivo: 'Control',
      );

      final enRango = await turnosRepository.getTurnosByRangoFecha(
        dia,
        dia.add(const Duration(hours: 23, minutes: 59)),
      );

      expect(enRango.map((t) => t.id), contains(turno.id));
    });
  });

  group('CreateTurnoUseCase — Esc.1.2 rechazo por solapamiento estricto', () {
    test('lanza TurnoOverlapException y NO persiste si hay intersección real', () async {
      final vet = await crearVeterinario();
      await crearMascota('m1');
      await crearMascota('m2');
      await turnosRepository.create(
        Turno.create(
          mascotaId: 'm1',
          veterinarioId: vet.id,
          fechaHoraInicio: dia.add(const Duration(hours: 10)),
          fechaHoraFin: dia.add(const Duration(hours: 11)),
          motivo: 'Control previo',
        ),
      );

      expect(
        () => useCase.call(
          veterinarioId: vet.id,
          mascotaId: 'm2',
          fechaHoraInicio: dia.add(const Duration(hours: 10, minutes: 30)),
          fechaHoraFin: dia.add(const Duration(hours: 11, minutes: 30)),
          motivo: 'Control nuevo',
        ),
        throwsA(isA<TurnoOverlapException>()),
      );

      final todos = await turnosRepository.getTurnosByVeterinario(vet.id);
      expect(todos, hasLength(1), reason: 'no debe persistirse el turno rechazado');
    });
  });

  group('CreateTurnoUseCase — Esc.1.3 turnos contiguos NO son solapamiento', () {
    test('crea el turno cuando fin_A == inicio_B (ambos coexisten)', () async {
      final vet = await crearVeterinario();
      await crearMascota('m1');
      await crearMascota('m2');
      await turnosRepository.create(
        Turno.create(
          mascotaId: 'm1',
          veterinarioId: vet.id,
          fechaHoraInicio: dia.add(const Duration(hours: 10)),
          fechaHoraFin: dia.add(const Duration(hours: 11)),
          motivo: 'Control previo',
        ),
      );

      final nuevo = await useCase.call(
        veterinarioId: vet.id,
        mascotaId: 'm2',
        fechaHoraInicio: dia.add(const Duration(hours: 11)),
        fechaHoraFin: dia.add(const Duration(hours: 12)),
        motivo: 'Control contiguo',
      );

      final todos = await turnosRepository.getTurnosByVeterinario(vet.id);
      expect(todos, hasLength(2));
      expect(todos.map((t) => t.id), contains(nuevo.id));
    });
  });

  group('CreateTurnoUseCase — Esc.1.4 rechazo por veterinario inexistente', () {
    test('lanza VeterinarioNotFoundException y NO persiste ningún turno', () async {
      expect(
        () => useCase.call(
          veterinarioId: 'V-NO-EXISTE',
          mascotaId: 'm1',
          fechaHoraInicio: dia.add(const Duration(hours: 10)),
          fechaHoraFin: dia.add(const Duration(hours: 11)),
          motivo: 'Control',
        ),
        throwsA(isA<VeterinarioNotFoundException>()),
      );

      final todos = await turnosRepository.getTurnosByVeterinario('V-NO-EXISTE');
      expect(todos, isEmpty);
    });
  });

  group('CreateTurnoUseCase — Esc.1.5 rechazo por mascota inexistente', () {
    test(
      'lanza MascotaNotFoundException y NO persiste ningún turno cuando '
      'mascotaId no existe en IMascotasRepository (enmienda §18.8 — cierra '
      'el gap documentado en §18.3)',
      () async {
        final vet = await crearVeterinario();

        expect(
          () => useCase.call(
            veterinarioId: vet.id,
            mascotaId: 'M-NO-EXISTE',
            fechaHoraInicio: dia.add(const Duration(hours: 10)),
            fechaHoraFin: dia.add(const Duration(hours: 11)),
            motivo: 'Control',
          ),
          throwsA(isA<MascotaNotFoundException>()),
        );

        final todos = await turnosRepository.getTurnosByVeterinario(vet.id);
        expect(todos, isEmpty, reason: 'no debe persistirse el turno rechazado');
      },
    );

    test('valida la mascota antes de comprobar solapamientos', () async {
      final vet = await crearVeterinario();
      await crearMascota('m1');
      await turnosRepository.create(
        Turno.create(
          mascotaId: 'm1',
          veterinarioId: vet.id,
          fechaHoraInicio: dia.add(const Duration(hours: 10)),
          fechaHoraFin: dia.add(const Duration(hours: 11)),
          motivo: 'Control previo',
        ),
      );

      // Horario solapado + mascota inexistente: debe fallar por
      // MascotaNotFoundException (chequeo anterior), no por TurnoOverlapException.
      expect(
        () => useCase.call(
          veterinarioId: vet.id,
          mascotaId: 'M-NO-EXISTE',
          fechaHoraInicio: dia.add(const Duration(hours: 10, minutes: 30)),
          fechaHoraFin: dia.add(const Duration(hours: 11, minutes: 30)),
          motivo: 'Control nuevo',
        ),
        throwsA(isA<MascotaNotFoundException>()),
      );
    });
  });

  group('CreateTurnoUseCase — filtrado de existentes para solapamiento', () {
    test('un turno Cancelado del mismo veterinario no bloquea por solapamiento', () async {
      final vet = await crearVeterinario();
      await crearMascota('m1');
      await crearMascota('m2');
      await turnosRepository.create(
        Turno.create(
          mascotaId: 'm1',
          veterinarioId: vet.id,
          fechaHoraInicio: dia.add(const Duration(hours: 10)),
          fechaHoraFin: dia.add(const Duration(hours: 11)),
          motivo: 'Control cancelado',
          estado: TurnoEstado.cancelado,
        ),
      );

      final turno = await useCase.call(
        veterinarioId: vet.id,
        mascotaId: 'm2',
        fechaHoraInicio: dia.add(const Duration(hours: 10, minutes: 30)),
        fechaHoraFin: dia.add(const Duration(hours: 11, minutes: 30)),
        motivo: 'Control nuevo',
      );

      expect(turno.estado, TurnoEstado.pendiente);
    });
  });
}
