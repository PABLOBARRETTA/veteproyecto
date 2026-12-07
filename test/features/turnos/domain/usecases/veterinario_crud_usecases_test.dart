import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/exceptions/turno_exceptions.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/create_veterinario_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/deactivate_veterinario_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/update_veterinario_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/veterinario_validator.dart';

class _FakeVeterinariosRepository implements IVeterinariosRepository {
  final Map<String, Veterinario> store = {};

  @override
  Future<void> create(Veterinario veterinario) async =>
      store[veterinario.id] = veterinario;

  @override
  Future<Veterinario?> getById(String id) async => store[id];

  @override
  Future<List<Veterinario>> getAll({bool soloActivos = true}) async => store.values
      .where((v) => !soloActivos || v.activo)
      .toList();

  @override
  Future<void> update(Veterinario veterinario) async =>
      store[veterinario.id] = veterinario;

  @override
  Future<void> deactivate(String id) async {
    final actual = store[id];
    if (actual == null) throw VeterinarioNotFoundException(id);
    store[id] = actual.copyWith(activo: false, fechaBaja: DateTime.now());
  }
}

Veterinario _vet({
  String id = 'v1',
  String nombre = 'Dra. Pérez',
  bool activo = true,
  DateTime? fechaBaja,
}) =>
    Veterinario(
      id: id,
      nombre: nombre,
      activo: activo,
      fechaAlta: DateTime(2026, 1, 1),
      fechaBaja: fechaBaja,
    );

void main() {
  late _FakeVeterinariosRepository repository;

  setUp(() => repository = _FakeVeterinariosRepository());

  group('CreateVeterinarioUseCase', () {
    test('crea con matrícula, teléfono, email y usuarioId normalizados', () async {
      final usecase = CreateVeterinarioUseCase(repository);

      final creado = await usecase.call(
        nombre: '  Dra. Pérez  ',
        especialidad: '  Cirugía ',
        matricula: '  MP-123 ',
        telefono: '  +54 9 11 5555 ',
        email: '  dra@vet.com ',
        usuarioId: ' u-admin ',
      );

      expect(repository.store, hasLength(1));
      expect(creado.id, isNotEmpty);
      expect(creado.nombre, 'Dra. Pérez');
      expect(creado.especialidad, 'Cirugía');
      expect(creado.matricula, 'MP-123');
      expect(creado.telefono, '+54 9 11 5555');
      expect(creado.email, 'dra@vet.com');
      expect(creado.usuarioId, 'u-admin');
      expect(creado.activo, isTrue);
      expect(repository.store[creado.id], creado);
    });

    test('rechaza nombre inválido y email malformado sin persistir', () async {
      final usecase = CreateVeterinarioUseCase(repository);

      expect(
        () => usecase.call(nombre: ' '),
        throwsA(isA<VeterinarioValidationException>()),
      );
      expect(
        () => usecase.call(nombre: 'Dra. Pérez', email: 'sin-arroba'),
        throwsA(isA<VeterinarioValidationException>()),
      );
      expect(repository.store, isEmpty);
    });
  });

  group('UpdateVeterinarioUseCase', () {
    test('actualiza datos conservando fechaAlta y estado', () async {
      repository.store['v1'] = _vet();
      final usecase = UpdateVeterinarioUseCase(repository);

      final actualizado = await usecase.call(
        id: 'v1',
        nombre: 'Dra. Pérez López',
        matricula: 'MP-999',
        telefono: '',
        email: 'nueva@vet.com',
      );

      expect(actualizado.nombre, 'Dra. Pérez López');
      expect(actualizado.matricula, 'MP-999');
      expect(actualizado.telefono, isNull);
      expect(actualizado.email, 'nueva@vet.com');
      expect(actualizado.fechaAlta, DateTime(2026, 1, 1));
      expect(actualizado.activo, isTrue);
      expect(repository.store['v1'], actualizado);
    });

    test('lanza NotFound si no existe e Inactivo si está dado de baja', () async {
      final usecase = UpdateVeterinarioUseCase(repository);

      expect(
        () => usecase.call(id: 'inexistente', nombre: 'Nombre'),
        throwsA(isA<VeterinarioNotFoundException>()),
      );

      repository.store['v2'] = _vet(id: 'v2', activo: false);
      expect(
        () => usecase.call(id: 'v2', nombre: 'Nombre'),
        throwsA(isA<VeterinarioInactivoException>()),
      );
    });
  });

  group('DeactivateVeterinarioUseCase', () {
    test('hace baja lógica preservando los datos del veterinario', () async {
      final original = _vet().copyWith(matricula: 'MP-123', email: 'a@b.com');
      repository.store['v1'] = original;
      final usecase = DeactivateVeterinarioUseCase(repository);

      await usecase.call('v1');

      final dadoDeBaja = repository.store['v1']!;
      expect(dadoDeBaja.activo, isFalse);
      expect(dadoDeBaja.fechaBaja, isNotNull);
      expect(dadoDeBaja.matricula, 'MP-123');
      expect(dadoDeBaja.email, 'a@b.com');
      expect(dadoDeBaja.fechaAlta, original.fechaAlta);
    });

    test('es idempotente y falla con id inexistente', () async {
      repository.store['v1'] = _vet();
      final usecase = DeactivateVeterinarioUseCase(repository);

      await usecase.call('v1');
      final fechaBaja = repository.store['v1']!.fechaBaja;
      await usecase.call('v1');

      expect(repository.store['v1']!.fechaBaja, fechaBaja);
      expect(
        () => usecase.call('otro'),
        throwsA(isA<VeterinarioNotFoundException>()),
      );
    });
  });
}
