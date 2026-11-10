import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/list_propietarios_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/propietarios_query.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/reactivate_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/update_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

void main() {
  late Directory tempDir;
  late Box box;
  late ProviderContainer container;

  setUpAll(() async {
    tempDir =
        await Directory.systemTemp.createTemp('hive_propietarios_provider_');
    Hive.init(tempDir.path);
    box = await Hive.openBox('propietarios');
  });

  setUp(() async {
    await box.clear();
    container = ProviderContainer();
  });

  tearDown(() {
    container.dispose();
  });

  tearDownAll(() async {
    await Hive.close();
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      await tempDir.delete(recursive: true);
    } catch (e) {
      debugPrint('Warning: no se pudo borrar tempDir (no crítico): $e');
    }
  });

  Future<Propietario> seed({
    required String id,
    required String nombre,
    String apellido = 'Pérez',
    String telefono = '123456789',
    String? dni,
    String? email,
    bool estado = true,
    DateTime? fechaAlta,
    DateTime? fechaBaja,
  }) async {
    final propietario = Propietario(
      id: id,
      nombre: nombre,
      apellido: apellido,
      telefono: telefono,
      dni: dni,
      email: email,
      estado: estado,
      fechaAlta: fechaAlta ?? DateTime(2024, 1, 1),
      fechaBaja: fechaBaja,
    );
    await container.read(propietariosRepositoryProvider).create(propietario);
    return propietario;
  }

  group('providers de mutación de propietarios', () {
    test(
        'updatePropietarioUseCaseProvider persiste los cambios vía repositorio',
        () async {
      final original = await seed(id: 'p1', nombre: 'Juan', apellido: 'Pérez');

      final useCase = container.read(updatePropietarioUseCaseProvider);
      expect(useCase, isA<UpdatePropietarioUseCase>());

      final actualizado = original.copyWith(
        nombre: 'Juana',
        email: 'juana@mail.com',
      );
      final result = await useCase(actualizado);

      expect(result.nombre, 'Juana');
      final stored =
          await container.read(propietariosRepositoryProvider).getById('p1');
      expect(stored!.nombre, 'Juana');
      expect(stored.email, 'juana@mail.com');
    });

    test(
        'reactivatePropietarioUseCaseProvider reactiva un propietario inactivo',
        () async {
      await seed(
        id: 'p2',
        nombre: 'Ana',
        estado: false,
        fechaBaja: DateTime(2024, 2, 1),
      );

      final useCase = container.read(reactivatePropietarioUseCaseProvider);
      expect(useCase, isA<ReactivatePropietarioUseCase>());

      final ok = await useCase('p2');

      expect(ok, isTrue);
      final stored =
          await container.read(propietariosRepositoryProvider).getById('p2');
      expect(stored!.estado, isTrue);
      expect(stored.fechaBaja, isNull);
    });

    test('listPropietariosUseCaseProvider resuelve la cadena completa', () {
      final useCase = container.read(listPropietariosUseCaseProvider);

      expect(useCase, isA<ListPropietariosUseCase>());
    });
  });

  group('propietariosPagedProvider', () {
    test('excluye inactivos por defecto y ordena por apellido y nombre',
        () async {
      await seed(id: '1', nombre: 'Zoe', apellido: 'Bravo');
      await seed(id: '2', nombre: 'Ana', apellido: 'Alvarez');
      await seed(
        id: '3',
        nombre: 'Beto',
        apellido: 'Castro',
        estado: false,
        fechaBaja: DateTime(2024, 1, 1),
      );

      final paged = await container
          .read(propietariosPagedProvider(const PropietariosQuery()).future);

      expect(paged.totalItems, 2);
      expect(paged.items.map((p) => p.id).toList(), ['2', '1']);
    });

    test('incluye inactivos cuando showInactive es true', () async {
      await seed(id: '1', nombre: 'Zoe', apellido: 'Bravo');
      await seed(
        id: '2',
        nombre: 'Beto',
        apellido: 'Castro',
        estado: false,
        fechaBaja: DateTime(2024, 1, 1),
      );

      final paged = await container.read(
        propietariosPagedProvider(
          const PropietariosQuery(showInactive: true),
        ).future,
      );

      expect(paged.totalItems, 2);
      expect(paged.items.map((p) => p.id).toList(), ['1', '2']);
    });

    test('filtra por búsqueda parcial de apellido', () async {
      await seed(id: '1', nombre: 'Zoe', apellido: 'Bravo');
      await seed(id: '2', nombre: 'Ana', apellido: 'Alvarez');

      final paged = await container.read(
        propietariosPagedProvider(
          const PropietariosQuery(search: 'bra'),
        ).future,
      );

      expect(paged.totalItems, 1);
      expect(paged.items.single.id, '1');
    });

    test('pagina y clampea la página fuera de rango', () async {
      await seed(id: '1', nombre: 'Uno', apellido: 'Alvarez');
      await seed(id: '2', nombre: 'Dos', apellido: 'Bravo');
      await seed(id: '3', nombre: 'Tres', apellido: 'Castro');

      final primera = await container.read(
        propietariosPagedProvider(
          const PropietariosQuery(pageSize: 2),
        ).future,
      );
      expect(primera.items.map((p) => p.id).toList(), ['1', '2']);
      expect(primera.totalPages, 2);
      expect(primera.hasNextPage, isTrue);

      final fueraDeRango = await container.read(
        propietariosPagedProvider(
          const PropietariosQuery(page: 99, pageSize: 2),
        ).future,
      );
      expect(fueraDeRango.page, 2);
      expect(fueraDeRango.items.map((p) => p.id).toList(), ['3']);
    });
  });

  group('invalidatePropietariosProviders (REQ-008)', () {
    test('invalida list, paged y by-id cuando recibe un id', () {
      final calls = <ProviderOrFamily>[];

      invalidatePropietariosProviders(calls.add, propietarioId: 'p1');

      expect(calls, contains(propietariosListProvider));
      expect(calls, contains(propietariosPagedProvider));
      expect(calls, contains(getPropietarioByIdProvider('p1')));
      expect(calls, hasLength(3));
    });

    test('sin id invalida solo list y paged', () {
      final calls = <ProviderOrFamily>[];

      invalidatePropietariosProviders(calls.add);

      expect(calls, contains(propietariosListProvider));
      expect(calls, contains(propietariosPagedProvider));
      expect(calls, hasLength(2));
    });
  });
}
