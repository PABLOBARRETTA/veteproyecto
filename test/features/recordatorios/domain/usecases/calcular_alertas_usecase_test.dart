import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/calcular_alertas_usecase.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';

Mascota _mascota({
  String id = 'm1',
  String propietarioId = 'p1',
  bool estado = true,
}) {
  return Mascota(
    id: id,
    nombre: 'Luna',
    especie: Especie.perro,
    sexo: Sexo.macho,
    propietarioId: propietarioId,
    estado: estado,
    fechaAlta: DateTime(2025, 1, 1),
  );
}

Propietario _propietario({
  String id = 'p1',
  bool estado = true,
}) {
  return Propietario(
    id: id,
    nombre: 'Ana',
    apellido: 'Pérez',
    telefono: '+54 9 11 1234-5678',
    estado: estado,
    fechaAlta: DateTime(2025, 1, 1),
  );
}

void main() {
  const useCase = CalcularAlertasUseCase();
  final now = DateTime(2026, 6, 1, 12);

  Turno turno({
    String id = 't1',
    required DateTime inicio,
    TurnoEstado estado = TurnoEstado.pendiente,
    String mascotaId = 'm1',
  }) {
    return Turno(
      id: id,
      mascotaId: mascotaId,
      veterinarioId: 'v1',
      fechaHoraInicio: inicio,
      fechaHoraFin: inicio.add(const Duration(minutes: 30)),
      estado: estado,
      motivo: 'Control',
      fechaAlta: DateTime(2025, 1, 1),
    );
  }

  Consulta vacuna(
    DateTime? vence, {
    String mascotaId = 'm1',
    bool activa = true,
    String? nombre,
  }) {
    final consulta = Consulta.create(
      mascotaId: mascotaId,
      fechaConsulta: DateTime(2020, 1, 1),
      motivo: 'Vacunación anual',
      veterinario: 'Dr. García',
      tipoEvento: TipoEvento.vacunacion,
      nombreVacuna: nombre,
      fechaVencimientoVacuna: vence,
    );
    return activa ? consulta : consulta.copyWith(activa: false);
  }

  Consulta desparasitacion(
    DateTime? vence, {
    String mascotaId = 'm1',
    bool activa = true,
    String? producto,
  }) {
    final consulta = Consulta.create(
      mascotaId: mascotaId,
      fechaConsulta: DateTime(2020, 1, 1),
      motivo: 'Desparasitación',
      veterinario: 'Dr. García',
      tipoEvento: TipoEvento.desparasitacion,
      productoDesparasitante: producto,
      fechaVencimientoDesparasitacion: vence,
    );
    return activa ? consulta : consulta.copyWith(activa: false);
  }

  List<Alerta> calcular({
    List<Turno> turnos = const [],
    List<Consulta> consultas = const [],
    Map<String, Mascota>? mascotas,
    Map<String, Propietario>? propietarios,
    ConfiguracionRecordatorios config = ConfiguracionRecordatorios.porDefecto,
    Set<String> clavesEnviadas = const {},
  }) {
    return useCase(
      turnos: turnos,
      consultas: consultas,
      mascotas: mascotas ?? {'m1': _mascota()},
      propietarios: propietarios ?? {'p1': _propietario()},
      config: config,
      clavesEnviadas: clavesEnviadas,
      now: now,
    );
  }

  String claveTurno(String id, DateTime fecha) =>
      'turno:$id:${fecha.toIso8601String()}';

  String claveSanitaria(
    TipoAlerta tipo,
    String mascotaId,
    DateTime fecha, {
    String? vacuna,
  }) {
    final base = '${tipo.name}:$mascotaId';
    return vacuna == null
        ? '$base:${fecha.toIso8601String()}'
        : '$base:$vacuna:${fecha.toIso8601String()}';
  }

  group('CalcularAlertasUseCase — REQ-001 turnos próximos', () {
    test('turno pendiente dentro de la ventana genera alerta', () {
      final alertas = calcular(
        turnos: [turno(inicio: now.add(const Duration(hours: 30)))],
      );

      expect(alertas, hasLength(1));
      expect(alertas.single.tipo, TipoAlerta.turno);
      expect(alertas.single.mascotaNombre, 'Luna');
      expect(alertas.single.propietarioNombre, 'Ana');
      expect(alertas.single.telefonoRaw, '+54 9 11 1234-5678');
      expect(alertas.single.vencida, isFalse);
    });

    test('turno fuera de la ventana no genera alerta', () {
      final alertas = calcular(
        turnos: [turno(inicio: now.add(const Duration(hours: 72)))],
      );

      expect(alertas, isEmpty);
    });

    test('turno terminal no genera alerta', () {
      final alertas = calcular(
        turnos: [
          turno(
            inicio: now.add(const Duration(hours: 10)),
            estado: TurnoEstado.cancelado,
          ),
        ],
      );

      expect(alertas, isEmpty);
    });

    test('turno vencido no genera alerta', () {
      final alertas = calcular(
        turnos: [turno(inicio: now.subtract(const Duration(hours: 1)))],
      );

      expect(alertas, isEmpty);
    });

    test('mascota dada de baja no genera alerta', () {
      final alertas = calcular(
        turnos: [turno(inicio: now.add(const Duration(hours: 10)))],
        mascotas: {'m1': _mascota(estado: false)},
      );

      expect(alertas, isEmpty);
    });

    test('propietario dado de baja no genera alerta', () {
      final alertas = calcular(
        turnos: [turno(inicio: now.add(const Duration(hours: 10)))],
        propietarios: {'p1': _propietario(estado: false)},
      );

      expect(alertas, isEmpty);
    });

    test('alerta ya gestionada no se repite', () {
      final fecha = now.add(const Duration(hours: 10));
      final alertas = calcular(
        turnos: [turno(inicio: fecha)],
        clavesEnviadas: {claveTurno('t1', fecha)},
      );

      expect(alertas, isEmpty);
    });

    test('ordena por fecha del evento ascendente', () {
      final cercano = now.add(const Duration(hours: 10));
      final lejano = now.add(const Duration(hours: 40));

      final alertas = calcular(
        turnos: [
          turno(id: 't2', inicio: lejano),
          turno(id: 't1', inicio: cercano),
        ],
      );

      expect(
        alertas.map((a) => a.clave).toList(),
        [claveTurno('t1', cercano), claveTurno('t2', lejano)],
      );
    });
  });

  group('CalcularAlertasUseCase — REQ-002 configuración', () {
    test('ventana menor excluye el turno', () {
      final alertas = calcular(
        turnos: [turno(inicio: now.add(const Duration(hours: 30)))],
        config: const ConfiguracionRecordatorios(anticipacionTurnosHoras: 24),
      );

      expect(alertas, isEmpty);
    });

    test('turnos desactivados no generan alertas', () {
      final alertas = calcular(
        turnos: [turno(inicio: now.add(const Duration(hours: 10)))],
        config: const ConfiguracionRecordatorios(turnosActivos: false),
      );

      expect(alertas, isEmpty);
    });

    test('sanitarias desactivadas no generan alertas', () {
      final alertas = calcular(
        consultas: [vacuna(now.add(const Duration(days: 10)))],
        config: const ConfiguracionRecordatorios(sanitariasActivas: false),
      );

      expect(alertas, isEmpty);
    });
  });

  group('CalcularAlertasUseCase — REQ-006 anti-duplicados', () {
    test('reprogramar a otra fecha dentro de la ventana genera nueva alerta', () {
      final fechaAnterior = now.add(const Duration(hours: 10));
      final fechaNueva = now.add(const Duration(hours: 20));

      final alertas = calcular(
        turnos: [turno(inicio: fechaNueva)],
        clavesEnviadas: {claveTurno('t1', fechaAnterior)},
      );

      expect(alertas, hasLength(1));
      expect(alertas.single.clave, claveTurno('t1', fechaNueva));
    });
  });

  group('CalcularAlertasUseCase — REQ-008 vacunación', () {
    test('vacuna dentro de la ventana genera alerta', () {
      final vence = now.add(const Duration(days: 10));
      final alertas = calcular(consultas: [vacuna(vence)]);

      expect(alertas, hasLength(1));
      expect(alertas.single.tipo, TipoAlerta.vacunacion);
      expect(alertas.single.fechaEvento, vence);
      expect(alertas.single.vencida, isFalse);
      expect(alertas.single.motivo, contains('Vacunación'));
      expect(alertas.single.motivo, contains('Luna'));
    });

    test('vacuna vencida se muestra como vencida', () {
      final alertas = calcular(
        consultas: [vacuna(now.subtract(const Duration(days: 5)))],
      );

      expect(alertas, hasLength(1));
      expect(alertas.single.vencida, isTrue);
    });

    test('toma la mayor fecha de vencimiento entre consultas activas', () {
      final primera = now.add(const Duration(days: 5));
      final segunda = now.add(const Duration(days: 15));

      final alertas = calcular(
        consultas: [vacuna(primera), vacuna(segunda)],
      );

      expect(alertas, hasLength(1));
      expect(alertas.single.fechaEvento, segunda);
      expect(
        alertas.single.clave,
        claveSanitaria(
          TipoAlerta.vacunacion,
          'm1',
          segunda,
          vacuna: 'vacunación anual',
        ),
      );
    });

    test('consulta sin fecha de vencimiento no genera alerta', () {
      final alertas = calcular(consultas: [vacuna(null)]);

      expect(alertas, isEmpty);
    });

    test('consulta de vacunación inactiva no genera alerta', () {
      final alertas = calcular(
        consultas: [vacuna(now.add(const Duration(days: 10)), activa: false)],
      );

      expect(alertas, isEmpty);
    });

    test('vacuna fuera de la ventana no genera alerta', () {
      final alertas = calcular(
        consultas: [vacuna(now.add(const Duration(days: 40)))],
      );

      expect(alertas, isEmpty);
    });
  });

  group('CalcularAlertasUseCase — REQ-043 nombre y agrupación por vacuna', () {
    test('la alerta incluye el nombre de la vacuna', () {
      final alertas = calcular(
        consultas: [
          vacuna(now.add(const Duration(days: 10)), nombre: 'Rabia'),
        ],
      );

      expect(alertas, hasLength(1));
      expect(alertas.single.motivo, contains('Rabia'));
      expect(alertas.single.motivo, contains('Luna'));
    });

    test('cae al motivo cuando no hay nombreVacuna', () {
      final alertas = calcular(
        consultas: [vacuna(now.add(const Duration(days: 10)))],
      );

      expect(alertas, hasLength(1));
      expect(alertas.single.motivo, contains('Vacunación anual'));
    });

    test('dos vacunas distintas de la misma mascota generan dos alertas', () {
      final alertas = calcular(
        consultas: [
          vacuna(now.add(const Duration(days: 5)), nombre: 'Rabia'),
          vacuna(now.add(const Duration(days: 8)), nombre: 'Moquillo'),
        ],
      );

      expect(alertas, hasLength(2));
      expect(
        alertas.any((a) => a.motivo.contains('Rabia')),
        isTrue,
      );
      expect(
        alertas.any((a) => a.motivo.contains('Moquillo')),
        isTrue,
      );
    });

    test('mismo nombre con distinto casing se agrupa en una sola alerta', () {
      final segunda = now.add(const Duration(days: 12));
      final alertas = calcular(
        consultas: [
          vacuna(now.add(const Duration(days: 5)), nombre: 'Rabia'),
          vacuna(segunda, nombre: '  rabia '),
        ],
      );

      expect(alertas, hasLength(1));
      expect(alertas.single.fechaEvento, segunda);
    });

    test('respeta la clave legacy sin nombre de vacuna', () {
      final fecha = now.add(const Duration(days: 10));

      final alertas = calcular(
        consultas: [vacuna(fecha, nombre: 'Rabia')],
        clavesEnviadas: {
          claveSanitaria(TipoAlerta.vacunacion, 'm1', fecha),
        },
      );

      expect(alertas, isEmpty);
    });

    test('la deduplicación respeta la vacuna enviada', () {
      final fechaRabia = now.add(const Duration(days: 5));
      final fechaMoquillo = now.add(const Duration(days: 6));

      final alertas = calcular(
        consultas: [
          vacuna(fechaRabia, nombre: 'Rabia'),
          vacuna(fechaMoquillo, nombre: 'Moquillo'),
        ],
        clavesEnviadas: {
          claveSanitaria(
            TipoAlerta.vacunacion,
            'm1',
            fechaRabia,
            vacuna: 'rabia',
          ),
        },
      );

      expect(alertas, hasLength(1));
      expect(alertas.single.motivo, contains('Moquillo'));
    });
  });

  group('CalcularAlertasUseCase — REQ-009 desparasitación', () {
    test('refuerzo dentro de la ventana genera alerta', () {
      final vence = now.add(const Duration(days: 10));
      final alertas = calcular(consultas: [desparasitacion(vence)]);

      expect(alertas, hasLength(1));
      expect(alertas.single.tipo, TipoAlerta.desparasitacion);
      expect(alertas.single.fechaEvento, vence);
      expect(alertas.single.motivo, contains('Desparasitación'));
    });

    test('consulta sin fecha de refuerzo no genera alerta', () {
      final alertas = calcular(consultas: [desparasitacion(null)]);

      expect(alertas, isEmpty);
    });

    test('toma la mayor fecha de refuerzo entre consultas activas', () {
      final segunda = now.add(const Duration(days: 20));

      final alertas = calcular(
        consultas: [
          desparasitacion(now.add(const Duration(days: 3))),
          desparasitacion(segunda),
        ],
      );

      expect(alertas, hasLength(1));
      expect(alertas.single.fechaEvento, segunda);
    });

    test('agrupa por producto y no silencia refuerzos distintos', () {
      final bravecto = now.add(const Duration(days: 10));
      final milbemax = now.add(const Duration(days: 12));

      final alertas = calcular(
        consultas: [
          desparasitacion(bravecto, producto: 'Bravecto'),
          desparasitacion(milbemax, producto: 'Milbemax'),
        ],
      );

      expect(alertas, hasLength(2));
      expect(
        alertas.any((a) => a.motivo.contains('Bravecto')),
        isTrue,
      );
      expect(
        alertas.any((a) => a.motivo.contains('Milbemax')),
        isTrue,
      );
    });
  });

  group('CalcularAlertasUseCase — combinación', () {
    test('turnos y alertas sanitarias se combinan ordenados por fecha', () {
      final vence = now.add(const Duration(days: 2));
      final inicio = now.add(const Duration(hours: 10));

      final alertas = calcular(
        turnos: [turno(inicio: inicio)],
        consultas: [vacuna(vence)],
      );

      expect(alertas, hasLength(2));
      expect(alertas.first.tipo, TipoAlerta.turno);
      expect(alertas.last.tipo, TipoAlerta.vacunacion);
    });
  });
}
