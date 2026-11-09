import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_veterinarios_repository.dart';

/// Fake en memoria para validar el contrato de [IVeterinariosRepository]
/// (firmas de método y tipos de retorno) sin depender de Hive.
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

void main() {
  late IVeterinariosRepository repository;

  setUp(() {
    repository = _FakeVeterinariosRepository();
  });

  group('IVeterinariosRepository contract', () {
    test('create + getById round-trip', () async {
      final vet = Veterinario.create(nombre: 'Dra. Pérez');
      await repository.create(vet);

      final result = await repository.getById(vet.id);

      expect(result, isNotNull);
      expect(result!.id, vet.id);
      expect(result.nombre, 'Dra. Pérez');
    });

    test('getById devuelve null si no existe', () async {
      final result = await repository.getById('no-existe');
      expect(result, isNull);
    });

    test('getAll soloActivos=true excluye inactivos por defecto', () async {
      final activo = Veterinario.create(nombre: 'Dr. Activo');
      final inactivo = Veterinario.create(
        nombre: 'Dr. Inactivo',
      ).copyWith(activo: false);
      await repository.create(activo);
      await repository.create(inactivo);

      final result = await repository.getAll();

      expect(result.map((v) => v.id), contains(activo.id));
      expect(result.map((v) => v.id), isNot(contains(inactivo.id)));
    });

    test('getAll soloActivos=false incluye inactivos', () async {
      final inactivo = Veterinario.create(
        nombre: 'Dr. Inactivo',
      ).copyWith(activo: false);
      await repository.create(inactivo);

      final result = await repository.getAll(soloActivos: false);

      expect(result.map((v) => v.id), contains(inactivo.id));
    });

    test('update persiste cambios', () async {
      final vet = Veterinario.create(nombre: 'Dra. Pérez');
      await repository.create(vet);

      final actualizado = vet.copyWith(nombre: 'Dra. Pérez González');
      await repository.update(actualizado);

      final result = await repository.getById(vet.id);
      expect(result!.nombre, 'Dra. Pérez González');
    });

    test('deactivate marca activo=false', () async {
      final vet = Veterinario.create(nombre: 'Dra. Pérez');
      await repository.create(vet);

      await repository.deactivate(vet.id);

      final result = await repository.getAll(soloActivos: false);
      expect(result.firstWhere((v) => v.id == vet.id).activo, isFalse);
    });
  });
}
