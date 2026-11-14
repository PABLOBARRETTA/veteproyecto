import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/calcular_estado_dosis_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';

class _VencimientoSanitario {
  final TipoAlerta tipo;
  final String mascotaId;
  final DateTime fecha;

  /// Nombre visible de la vacuna (solo para vacunación).
  final String? vacunaNombre;

  /// Identidad normalizada de la vacuna, usada para agrupar y deduplicar.
  final String? vacunaClave;

  const _VencimientoSanitario(
    this.tipo,
    this.mascotaId,
    this.fecha, {
    this.vacunaNombre,
    this.vacunaClave,
  });
}

class CalcularAlertasUseCase {
  const CalcularAlertasUseCase({
    CalcularEstadoDosisUseCase calcularEstado =
        const CalcularEstadoDosisUseCase(),
  }) : _calcularEstado = calcularEstado;

  final CalcularEstadoDosisUseCase _calcularEstado;

  List<Alerta> call({
    required List<Turno> turnos,
    required List<Consulta> consultas,
    required Map<String, Mascota> mascotas,
    required Map<String, Propietario> propietarios,
    required ConfiguracionRecordatorios config,
    required Set<String> clavesEnviadas,
    required DateTime now,
  }) {
    final alertas = <Alerta>[];

    if (config.turnosActivos) {
      alertas.addAll(_alertasDeTurnos(
        turnos: turnos,
        mascotas: mascotas,
        propietarios: propietarios,
        config: config,
        clavesEnviadas: clavesEnviadas,
        now: now,
      ));
    }

    if (config.sanitariasActivas) {
      alertas.addAll(_alertasSanitarias(
        consultas: consultas,
        mascotas: mascotas,
        propietarios: propietarios,
        config: config,
        clavesEnviadas: clavesEnviadas,
        now: now,
      ));
    }

    alertas.sort((a, b) => a.fechaEvento.compareTo(b.fechaEvento));
    return alertas;
  }

  List<Alerta> _alertasDeTurnos({
    required List<Turno> turnos,
    required Map<String, Mascota> mascotas,
    required Map<String, Propietario> propietarios,
    required ConfiguracionRecordatorios config,
    required Set<String> clavesEnviadas,
    required DateTime now,
  }) {
    final limite = now.add(Duration(hours: config.anticipacionTurnosHoras));
    final alertas = <Alerta>[];

    for (final turno in turnos) {
      if (turno.estado != TurnoEstado.pendiente &&
          turno.estado != TurnoEstado.confirmado) {
        continue;
      }

      final fecha = turno.fechaHoraInicio;
      if (!fecha.isAfter(now) || fecha.isAfter(limite)) continue;

      final mascota = mascotas[turno.mascotaId];
      if (mascota == null || !mascota.isActive) continue;

      final propietario = propietarios[mascota.propietarioId];
      if (propietario == null || !propietario.estado) continue;

      final clave =
          '${TipoAlerta.turno.name}:${turno.id}:${fecha.toIso8601String()}';
      if (clavesEnviadas.contains(clave)) continue;

      alertas.add(Alerta(
        clave: clave,
        tipo: TipoAlerta.turno,
        mascotaId: mascota.id,
        mascotaNombre: mascota.nombre,
        propietarioId: propietario.id,
        propietarioNombre: propietario.nombre,
        fechaEvento: fecha,
        motivo: turno.motivo,
        telefonoRaw: propietario.telefono,
      ));
    }

    return alertas;
  }

  List<Alerta> _alertasSanitarias({
    required List<Consulta> consultas,
    required Map<String, Mascota> mascotas,
    required Map<String, Propietario> propietarios,
    required ConfiguracionRecordatorios config,
    required Set<String> clavesEnviadas,
    required DateTime now,
  }) {
    final limite = now.add(Duration(days: config.anticipacionSanitariasDias));
    final vigentes = <String, _VencimientoSanitario>{};

    for (final consulta in consultas) {
      if (!consulta.activa) continue;

      final DateTime? fecha;
      final TipoAlerta tipo;

      if (consulta.tipoEvento == TipoEvento.vacunacion) {
        fecha = consulta.fechaVencimientoVacuna;
        tipo = TipoAlerta.vacunacion;
      } else if (consulta.tipoEvento == TipoEvento.desparasitacion) {
        fecha = consulta.fechaVencimientoDesparasitacion;
        tipo = TipoAlerta.desparasitacion;
      } else {
        continue;
      }

      if (fecha == null) continue;

      // REQ-043: las vacunas se agrupan por mascota + vacuna; el resto de los
      // vencimientos sanitarios sigue agrupándose solo por mascota.
      final vacunaNombre =
          tipo == TipoAlerta.vacunacion ? _nombreVacuna(consulta) : null;
      final vacunaClave = vacunaNombre?.toLowerCase();

      final key = vacunaClave == null
          ? '${tipo.name}:${consulta.mascotaId}'
          : '${tipo.name}:${consulta.mascotaId}:$vacunaClave';
      final actual = vigentes[key];
      if (actual == null || fecha.isAfter(actual.fecha)) {
        vigentes[key] = _VencimientoSanitario(
          tipo,
          consulta.mascotaId,
          fecha,
          vacunaNombre: vacunaNombre,
          vacunaClave: vacunaClave,
        );
      }
    }

    final alertas = <Alerta>[];

    for (final vencimiento in vigentes.values) {
      final esVacunacion = vencimiento.tipo == TipoAlerta.vacunacion;
      var estaVencida = vencimiento.fecha.isBefore(now);

      if (esVacunacion) {
        // Regla compartida con el carnet (REQ-041/043).
        final estado = _calcularEstado(
          proximaDosis: vencimiento.fecha,
          now: now,
          diasAnticipacion: config.anticipacionSanitariasDias,
        );
        if (estado != EstadoDosis.proxima && estado != EstadoDosis.vencida) {
          continue;
        }
        estaVencida = estado == EstadoDosis.vencida;
      } else if (vencimiento.fecha.isAfter(limite)) {
        continue;
      }

      final mascota = mascotas[vencimiento.mascotaId];
      if (mascota == null || !mascota.isActive) continue;

      final propietario = propietarios[mascota.propietarioId];
      if (propietario == null || !propietario.estado) continue;

      final claveBase = '${vencimiento.tipo.name}:${mascota.id}:'
          '${vencimiento.fecha.toIso8601String()}';
      final clave = vencimiento.vacunaClave == null
          ? claveBase
          : '${vencimiento.tipo.name}:${mascota.id}:'
              '${vencimiento.vacunaClave}:'
              '${vencimiento.fecha.toIso8601String()}';
      // Retrocompatibilidad: antes de REQ-043 las vacunas se deduplicaban sin
      // el nombre, así que también se respeta esa clave legacy.
      if (clavesEnviadas.contains(clave) ||
          (vencimiento.vacunaClave != null &&
              clavesEnviadas.contains(claveBase))) {
        continue;
      }

      final motivo = esVacunacion && vencimiento.vacunaNombre != null
          ? '${vencimiento.tipo.label}: ${vencimiento.vacunaNombre} '
              'de ${mascota.nombre}'
          : '${vencimiento.tipo.label} de ${mascota.nombre}';

      alertas.add(Alerta(
        clave: clave,
        tipo: vencimiento.tipo,
        mascotaId: mascota.id,
        mascotaNombre: mascota.nombre,
        propietarioId: propietario.id,
        propietarioNombre: propietario.nombre,
        fechaEvento: vencimiento.fecha,
        motivo: motivo,
        vencida: estaVencida,
        telefonoRaw: propietario.telefono,
      ));
    }

    return alertas;
  }

  /// `nombreVacuna ?? motivo`, sin espacios extremos (REQ-042/043).
  String _nombreVacuna(Consulta consulta) {
    final nombre = consulta.nombreVacuna?.trim();
    if (nombre != null && nombre.isNotEmpty) {
      return nombre;
    }
    return consulta.motivo.trim();
  }
}
