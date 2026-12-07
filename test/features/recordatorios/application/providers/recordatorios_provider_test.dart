import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/core/providers/supabase_provider.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';

import '../../../../helpers/supabase_test_helpers.dart';

class MockTurnosRepository extends Mock implements ITurnosRepository {}

void main() {
  late Directory tempDir;
  late ProviderContainer container;
  late FakePostgrestBackend backend;
  late MockTurnosRepository turnosRepository;
  late List<Turno> turnos;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'supabase_recordatorios_provider_test_',
    );
    Hive.init(tempDir.path);
  });

  setUp(() async {
    await Hive.openBox<Map>('recordatorios');
    backend = FakePostgrestBackend('historias_clinicas');
    turnos = <Turno>[];
    turnosRepository = MockTurnosRepository();
    when(() => turnosRepository.getTurnosByRangoFecha(any(), any())).thenAnswer(
      (invocation) async {
        final inicio = invocation.positionalArguments[0] as DateTime;
        final fin = invocation.positionalArguments[1] as DateTime;
        return turnos
            .where((t) =>
                !t.fechaHoraInicio.isBefore(inicio) &&
                t.fechaHoraInicio.isBefore(fin))
            .toList();
      },
    );
    container = ProviderContainer(
      overrides: [
        supabaseClientProvider.overrideWithValue(backend.client),
        turnosRepositoryProvider.overrideWithValue(turnosRepository),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await Hive.box<Map>('recordatorios').clear();
    await Hive.box<Map>('recordatorios').close();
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

  Future<void> seedPropietario({
    String id = 'p1',
    String telefono = '+54 9 11 1234-5678',
  }) async {
    backend.rowsFor('propietarios').add({
      'id': id,
      'nombre': 'Ana',
      'apellido': 'Pérez',
      'telefono': telefono,
      'estado': true,
      'fecha_alta': DateTime(2026, 1, 1).toIso8601String(),
    });
  }

  Future<void> seedMascota({
    String id = 'm1',
    String propietarioId = 'p1',
  }) async {
    backend.rowsFor('mascotas').add({
      'id': id,
      'nombre': 'Firulais',
      'especie': 'perro',
      'sexo': 'macho',
      'propietario_id': propietarioId,
      'estado': true,
      'fecha_alta': DateTime(2026, 1, 1).toIso8601String(),
    });
  }

  Future<Turno> seedTurno({
    String mascotaId = 'm1',
    Duration desde = const Duration(hours: 24),
  }) async {
    final inicio = DateTime.now().add(desde);
    final turno = Turno.create(
      mascotaId: mascotaId,
      veterinarioId: 'v1',
      fechaHoraInicio: inicio,
      fechaHoraFin: inicio.add(const Duration(hours: 1)),
      motivo: 'Control',
    );
    turnos.add(turno);
    return turno;
  }

  Future<void> seedVacunacion({
    String mascotaId = 'm1',
    required DateTime fechaVencimiento,
  }) async {
    final fechaConsulta = DateTime.now().subtract(const Duration(days: 30));
    backend.rows.add({
      'id': 'c1',
      'mascota_id': mascotaId,
      'fecha_atencion': fechaConsulta.toIso8601String(),
      'motivo_consulta': 'Vacuna antirrábica',
      'veterinario_id': 'Dra. Ana',
      'adjuntos': [],
      'estado': 'finalizada',
      'activa': true,
      'fecha_alta': fechaConsulta.toIso8601String(),
      'tipo_evento': 'vacunacion',
      'lote_vacuna': 'L-001',
      'fecha_vencimiento_vacuna': fechaVencimiento.toIso8601String(),
    });
  }

  group('configuracionProvider', () {
    test('sin datos persistidos resuelve los defaults 48 h / 30 días',
        () async {
      final config = await container.read(configuracionProvider.future);

      expect(config, ConfiguracionRecordatorios.porDefecto);
    });

    test('refleja la configuración guardada en la caja', () async {
      const config = ConfiguracionRecordatorios(
        anticipacionTurnosHoras: 24,
        anticipacionSanitariasDias: 10,
      );
      await container.read(recordatoriosRepositoryProvider).guardarConfiguracion(
            config,
          );

      expect(await container.read(configuracionProvider.future), config);
    });
  });

  group('alertasProvider', () {
    test('sin datos devuelve lista vacía', () async {
      expect(await container.read(alertasProvider.future), isEmpty);
    });

    test('incluye un turno pendiente dentro de la ventana de 48 h', () async {
      await seedPropietario();
      await seedMascota();
      await seedTurno(desde: const Duration(hours: 24));

      final alertas = await container.read(alertasProvider.future);

      expect(alertas, hasLength(1));
      expect(alertas.single.tipo, TipoAlerta.turno);
      expect(alertas.single.mascotaNombre, 'Firulais');
      expect(alertas.single.telefonoRaw, '+54 9 11 1234-5678');
    });

    test('excluye turnos fuera de la ventana configurada', () async {
      await seedPropietario();
      await seedMascota();
      await seedTurno(desde: const Duration(hours: 72));

      expect(await container.read(alertasProvider.future), isEmpty);
    });

    test('incluye una vacunación próxima a vencer dentro de 30 días', () async {
      await seedPropietario();
      await seedMascota();
      await seedVacunacion(
        fechaVencimiento: DateTime.now().add(const Duration(days: 10)),
      );

      final alertas = await container.read(alertasProvider.future);

      expect(alertas, hasLength(1));
      expect(alertas.single.tipo, TipoAlerta.vacunacion);
      expect(alertas.single.vencida, isFalse);
    });
  });

  group('badgeCountProvider', () {
    test('cuenta las alertas calculadas', () async {
      await seedPropietario();
      await seedMascota();
      await seedTurno(desde: const Duration(hours: 24));

      await container.read(alertasProvider.future);

      expect(container.read(badgeCountProvider), 1);
    });

    test('es 0 mientras no hay datos', () async {
      await container.read(alertasProvider.future);

      expect(container.read(badgeCountProvider), 0);
    });
  });

  group('invalidateRecordatorios', () {
    test('marcar una alerta como enviada la quita de la bandeja y del badge',
        () async {
      await seedPropietario();
      await seedMascota();
      await seedTurno(desde: const Duration(hours: 24));

      final iniciales = await container.read(alertasProvider.future);
      expect(iniciales, hasLength(1));

      await container
          .read(recordatoriosRepositoryProvider)
          .marcarEnviada(iniciales.single.clave);
      invalidateRecordatorios(container.invalidate);

      expect(await container.read(alertasProvider.future), isEmpty);
      expect(container.read(badgeCountProvider), 0);
    });
  });
}
