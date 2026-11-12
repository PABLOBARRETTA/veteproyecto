import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/features/consultas/data/models/consulta_collection.dart';
import 'package:veteproyecto/features/mascotas/data/models/mascotas_table.dart';
import 'package:veteproyecto/features/mascotas/data/models/propietarios_table.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/turnos/data/models/turno_collection.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';

void main() {
  late Directory tempDir;
  late ProviderContainer container;

  setUpAll(() async {
    tempDir =
        await Directory.systemTemp.createTemp('hive_recordatorios_provider_test_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(TurnoCollectionAdapter());
  });

  setUp(() async {
    await Hive.openBox('mascotas');
    await Hive.openBox('propietarios');
    await Hive.openBox<Map>('consultas');
    await Hive.openBox<Map>('recordatorios');
    await Hive.openBox<TurnoCollection>('turnos');
    container = ProviderContainer();
  });

  tearDown(() async {
    container.dispose();
    await Hive.box('mascotas').clear();
    await Hive.box('propietarios').clear();
    await Hive.box<Map>('consultas').clear();
    await Hive.box<Map>('recordatorios').clear();
    await Hive.box<TurnoCollection>('turnos').clear();
    await Hive.box('mascotas').close();
    await Hive.box('propietarios').close();
    await Hive.box<Map>('consultas').close();
    await Hive.box<Map>('recordatorios').close();
    await Hive.box<TurnoCollection>('turnos').close();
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
    final propietario = PropietarioCollection(
      id: id,
      nombre: 'Ana',
      apellido: 'Pérez',
      telefono: telefono,
      fechaAlta: DateTime(2026, 1, 1),
    );
    await Hive.box('propietarios').put(id, propietario.toMap());
  }

  Future<void> seedMascota({
    String id = 'm1',
    String propietarioId = 'p1',
  }) async {
    final mascota = MascotaCollection(
      id: id,
      nombre: 'Firulais',
      especie: Especie.perro,
      sexo: Sexo.macho,
      propietarioId: propietarioId,
      fechaAlta: DateTime(2026, 1, 1),
    );
    await Hive.box('mascotas').put(id, mascota.toMap());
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
    await Hive.box<TurnoCollection>('turnos').put(
          turno.id,
          TurnoCollection.fromEntity(turno),
        );
    return turno;
  }

  Future<void> seedVacunacion({
    String mascotaId = 'm1',
    required DateTime fechaVencimiento,
  }) async {
    final consulta = ConsultaCollection(
      id: 'c1',
      mascotaId: mascotaId,
      fechaConsulta: DateTime.now().subtract(const Duration(days: 30)),
      motivo: 'Vacuna antirrábica',
      veterinario: 'Dra. Ana',
      adjuntos: const [],
      estado: 'finalizada',
      activa: true,
      fechaAlta: DateTime.now().subtract(const Duration(days: 30)),
      tipoEvento: 'vacunacion',
      loteVacuna: 'L-001',
      fechaVencimientoVacuna: fechaVencimiento,
    );
    await Hive.box<Map>('consultas').put(consulta.id, consulta.toMap());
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
