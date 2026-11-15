import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/repositories/i_consultas_repository.dart';
import 'package:veteproyecto/features/mascotas/data/repositories/mascotas_repository_impl.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/list_propietarios_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/propietarios_query.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/reactivate_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/update_propietario_usecase.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';

class MockMascotasRepositoryImpl extends Mock
    implements MascotasRepositoryImpl {}

class MockTurnosRepository extends Mock implements ITurnosRepository {}

class MockConsultasRepository extends Mock implements IConsultasRepository {}

Mascota _mascota({required String id, String nombre = 'Rex'}) {
  return Mascota(
    id: id,
    nombre: nombre,
    especie: Especie.perro,
    sexo: Sexo.macho,
    propietarioId: 'p1',
    fechaAlta: DateTime(2025, 1, 1),
  );
}

Turno _turno({
  required String id,
  required String mascotaId,
  required DateTime fecha,
  String motivo = 'Control anual',
}) {
  return Turno(
    id: id,
    mascotaId: mascotaId,
    veterinarioId: 'v1',
    fechaHoraInicio: fecha,
    fechaHoraFin: fecha.add(const Duration(minutes: 30)),
    estado: TurnoEstado.pendiente,
    motivo: motivo,
    fechaAlta: fecha,
  );
}

Consulta _consulta({
  required String id,
  required String mascotaId,
  required DateTime fecha,
  String motivo = 'Consulta general',
}) {
  return Consulta(
    id: id,
    mascotaId: mascotaId,
    fechaConsulta: fecha,
    motivo: motivo,
    veterinario: 'Dra. Gomez',
    adjuntos: const [],
    estado: ConsultaEstado.finalizada,
    activa: true,
    fechaAlta: fecha,
    tipoEvento: TipoEvento.consultaGeneral,
  );
}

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

  group('historialVisitasClienteProvider (REQ-050..053)', () {
    ProviderContainer buildContainer({
      required MockMascotasRepositoryImpl mascotas,
      required MockTurnosRepository turnos,
      required MockConsultasRepository consultas,
    }) {
      return ProviderContainer(
        overrides: [
          mascotasRepositoryProvider.overrideWithValue(mascotas),
          turnosRepositoryProvider.overrideWithValue(turnos),
          consultasRepositoryProvider.overrideWithValue(consultas),
        ],
      );
    }

    test('agrega visitas de todas las mascotas en orden DESC', () async {
      final mascotasRepo = MockMascotasRepositoryImpl();
      final turnosRepo = MockTurnosRepository();
      final consultasRepo = MockConsultasRepository();

      when(() => mascotasRepo.getByPropietarioId('p1')).thenAnswer(
        (_) async => [
          _mascota(id: 'm1', nombre: 'Rex'),
          _mascota(id: 'm2', nombre: 'Michi'),
        ],
      );
      when(() => turnosRepo.getTurnosByMascotaId('m1')).thenAnswer(
        (_) async => [
          _turno(
            id: 't1',
            mascotaId: 'm1',
            fecha: DateTime(2025, 3, 1),
          ),
        ],
      );
      when(() => consultasRepo.getByMascotaId('m1'))
          .thenAnswer((_) async => const <Consulta>[]);
      when(() => turnosRepo.getTurnosByMascotaId('m2'))
          .thenAnswer((_) async => const <Turno>[]);
      when(() => consultasRepo.getByMascotaId('m2')).thenAnswer(
        (_) async => [
          _consulta(
            id: 'c1',
            mascotaId: 'm2',
            fecha: DateTime(2025, 4, 1),
          ),
        ],
      );

      final container = buildContainer(
        mascotas: mascotasRepo,
        turnos: turnosRepo,
        consultas: consultasRepo,
      );
      addTearDown(container.dispose);

      final visitas =
          await container.read(historialVisitasClienteProvider('p1').future);

      expect(visitas.map((v) => v.id).toList(), ['c1', 't1']);
      expect(visitas.first.tipo.name, 'consulta');
      expect(visitas.last.tipo.name, 'turno');
    });

    test('cliente sin mascotas devuelve historial vacio', () async {
      final mascotasRepo = MockMascotasRepositoryImpl();
      final turnosRepo = MockTurnosRepository();
      final consultasRepo = MockConsultasRepository();

      when(() => mascotasRepo.getByPropietarioId('p1'))
          .thenAnswer((_) async => const <Mascota>[]);

      final container = buildContainer(
        mascotas: mascotasRepo,
        turnos: turnosRepo,
        consultas: consultasRepo,
      );
      addTearDown(container.dispose);

      final visitas =
          await container.read(historialVisitasClienteProvider('p1').future);

      expect(visitas, isEmpty);
    });

    test('propaga el error del repositorio como estado de error', () async {
      final mascotasRepo = MockMascotasRepositoryImpl();
      final turnosRepo = MockTurnosRepository();
      final consultasRepo = MockConsultasRepository();

      when(() => mascotasRepo.getByPropietarioId('p1'))
          .thenThrow(Exception('fallo de lectura'));

      final container = buildContainer(
        mascotas: mascotasRepo,
        turnos: turnosRepo,
        consultas: consultasRepo,
      );
      addTearDown(container.dispose);

      await expectLater(
        container.read(historialVisitasClienteProvider('p1').future),
        throwsA(isA<Exception>()),
      );
    });
  });
}
