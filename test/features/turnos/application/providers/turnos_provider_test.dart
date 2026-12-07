import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/core/providers/supabase_provider.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/data/models/lista_espera_entry_collection.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/confirm_turno_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/mark_turno_atendido_usecase.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

import '../../../../helpers/supabase_test_helpers.dart';

Map<String, dynamic> _turnoRow(Turno turno) => {
      'id': turno.id,
      'mascota_id': turno.mascotaId,
      'veterinario_id': turno.veterinarioId,
      'fecha_hora_inicio': turno.fechaHoraInicio.toIso8601String(),
      'fecha_hora_fin': turno.fechaHoraFin.toIso8601String(),
      'estado': turno.estado.name,
      'motivo': turno.motivo,
      'fecha_alta': turno.fechaAlta.toIso8601String(),
    };

Map<String, dynamic> _veterinarioRow(Veterinario veterinario) => {
      'id': veterinario.id,
      'nombre': veterinario.nombre,
      'usuario_id': veterinario.usuarioId,
      'activo': veterinario.activo,
      'fecha_alta': veterinario.fechaAlta.toIso8601String(),
    };

void main() {
  late Directory tempDir;
  late ProviderContainer container;
  late FakePostgrestBackend backend;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'supabase_turnos_provider_test_',
    );
    Hive.init(tempDir.path);
    Hive.registerAdapter(ListaEsperaEntryCollectionAdapter());
  });

  setUp(() async {
    await Hive.openBox<ListaEsperaEntryCollection>('lista_espera');
    backend = FakePostgrestBackend('turnos');
    container = ProviderContainer(
      overrides: [
        supabaseClientProvider.overrideWithValue(backend.client),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await Hive.box<ListaEsperaEntryCollection>('lista_espera').clear();
    await Hive.box<ListaEsperaEntryCollection>('lista_espera').close();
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

  test('resuelve la cadena repositorio→caso de uso sin errores', () {
    expect(() => container.read(createTurnoUseCaseProvider), returnsNormally);
    expect(() => container.read(rescheduleTurnoUseCaseProvider), returnsNormally);
    expect(() => container.read(cancelTurnoUseCaseProvider), returnsNormally);
    expect(
      () => container.read(promoteListaEsperaEntryUseCaseProvider),
      returnsNormally,
    );
    expect(
      () => container.read(getTurnosByRangoFechaUseCaseProvider),
      returnsNormally,
    );
    expect(
      () => container.read(getPromotableListaEsperaEntriesUseCaseProvider),
      returnsNormally,
    );
  });

  test('selectedVeterinarioIdProvider inicia en null', () {
    expect(container.read(selectedVeterinarioIdProvider), isNull);
  });

  test('selectedDateProvider inicia hoy y puede actualizarse', () {
    final inicial = container.read(selectedDateProvider);
    final hoy = DateTime.now();
    expect(inicial.year, hoy.year);
    expect(inicial.month, hoy.month);
    expect(inicial.day, hoy.day);

    final nuevaFecha = DateTime(2026, 1, 1);
    container.read(selectedDateProvider.notifier).state = nuevaFecha;
    expect(container.read(selectedDateProvider), nuevaFecha);
  });

  test('turnosByRangoFechaProvider para un rango sin turnos devuelve AsyncData([])',
      () async {
    final rango = (
      inicio: DateTime(2026, 1, 1),
      fin: DateTime(2026, 1, 2),
    );
    final resultado = await container.read(turnosByRangoFechaProvider(rango).future);
    expect(resultado, isEmpty);
  });

  test('veterinariosActivosProvider resuelve a AsyncData<List<Veterinario>>',
      () async {
    final resultado = await container.read(veterinariosActivosProvider.future);
    expect(resultado, isA<List<Veterinario>>());
    expect(resultado, isEmpty);
  });

  group('providers de confirmación/atención (REQ-003/REQ-004)', () {
    test('confirmTurnoUseCaseProvider y markTurnoAtendidoUseCaseProvider resuelven',
        () {
      expect(
        () => container.read(confirmTurnoUseCaseProvider),
        returnsNormally,
      );
      expect(
        () => container.read(markTurnoAtendidoUseCaseProvider),
        returnsNormally,
      );
      expect(
        container.read(confirmTurnoUseCaseProvider),
        isA<ConfirmTurnoUseCase>(),
      );
      expect(
        container.read(markTurnoAtendidoUseCaseProvider),
        isA<MarkTurnoAtendidoUseCase>(),
      );
    });
  });

  group('turnoByIdProvider (REQ-002)', () {
    test('devuelve el turno sembrado en el backend', () async {
      final turno = Turno.create(
        mascotaId: 'm1',
        veterinarioId: 'v1',
        fechaHoraInicio: DateTime(2026, 5, 1, 10),
        fechaHoraFin: DateTime(2026, 5, 1, 11),
        motivo: 'Control',
      );
      backend.rowsFor('turnos').add(_turnoRow(turno));

      final resultado =
          await container.read(turnoByIdProvider(turno.id).future);

      expect(resultado, isNotNull);
      expect(resultado!.id, turno.id);
      expect(resultado.estado, TurnoEstado.pendiente);
    });

    test('devuelve null para un id inexistente', () async {
      final resultado =
          await container.read(turnoByIdProvider('no-existe').future);
      expect(resultado, isNull);
    });
  });

  group('veterinarioByIdProvider', () {
    test('devuelve el veterinario sembrado en el backend', () async {
      final veterinario = Veterinario(
        id: 'v1',
        nombre: 'Dra. Ana',
        activo: true,
        fechaAlta: DateTime(2026, 1, 1),
      );
      backend.rowsFor('veterinarios').add(_veterinarioRow(veterinario));

      final resultado =
          await container.read(veterinarioByIdProvider('v1').future);

      expect(resultado, isNotNull);
      expect(resultado!.id, 'v1');
      expect(resultado.nombre, 'Dra. Ana');
    });

    test('devuelve null para un id inexistente', () async {
      final resultado =
          await container.read(veterinarioByIdProvider('no-existe').future);
      expect(resultado, isNull);
    });
  });

  group('veterinarioActualProvider', () {
    test('vincula el id del usuario con el usuarioId del veterinario', () async {
      final veterinario = Veterinario(
        id: 'v-usuario',
        nombre: 'Dra. Ana',
        usuarioId: 'u-vet',
        activo: true,
        fechaAlta: DateTime(2026, 1, 1),
      );
      backend.rowsFor('veterinarios').add(_veterinarioRow(veterinario));
      final usuario = Usuario(
        id: 'u-vet',
        nombre: 'Ana',
        email: 'ana@vet.com',
        rol: RolUsuario.veterinario,
        fechaAlta: DateTime(2026, 1, 1),
      );
      final localContainer = ProviderContainer(
        overrides: [
          usuarioActualProvider.overrideWithValue(usuario),
          supabaseClientProvider.overrideWithValue(backend.client),
        ],
      );
      addTearDown(localContainer.dispose);

      final resultado =
          await localContainer.read(veterinarioActualProvider.future);

      expect(resultado, isNotNull);
      expect(resultado!.id, veterinario.id);
    });

    test('devuelve null cuando el usuario no tiene veterinario vinculado',
        () async {
      final usuario = Usuario(
        id: 'u-sin-vet',
        nombre: 'Luis',
        email: 'luis@vet.com',
        rol: RolUsuario.veterinario,
        fechaAlta: DateTime(2026, 1, 1),
      );
      final localContainer = ProviderContainer(
        overrides: [
          usuarioActualProvider.overrideWithValue(usuario),
          supabaseClientProvider.overrideWithValue(backend.client),
        ],
      );
      addTearDown(localContainer.dispose);

      final resultado =
          await localContainer.read(veterinarioActualProvider.future);

      expect(resultado, isNull);
    });
  });
}
