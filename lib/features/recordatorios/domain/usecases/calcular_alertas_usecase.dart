import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/models/dosis_desparasitacion.dart';
import 'package:veteproyecto/features/consultas/domain/models/dosis_vacuna.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/construir_carnet_desparasitacion_usecase.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/construir_carnet_vacunacion_usecase.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';

class CalcularAlertasUseCase {
  const CalcularAlertasUseCase({
    ConstruirCarnetVacunacionUseCase construirCarnetVacunacion =
        const ConstruirCarnetVacunacionUseCase(),
    ConstruirCarnetDesparasitacionUseCase construirCarnetDesparasitacion =
        const ConstruirCarnetDesparasitacionUseCase(),
  })  : _construirCarnetVacunacion = construirCarnetVacunacion,
        _construirCarnetDesparasitacion = construirCarnetDesparasitacion;

  final ConstruirCarnetVacunacionUseCase _construirCarnetVacunacion;
  final ConstruirCarnetDesparasitacionUseCase _construirCarnetDesparasitacion;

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
    final consultasPorMascota = <String, List<Consulta>>{};

    for (final consulta in consultas) {
      if (!consulta.activa) continue;
      if (consulta.tipoEvento != TipoEvento.vacunacion &&
          consulta.tipoEvento != TipoEvento.desparasitacion) {
        continue;
      }
      consultasPorMascota
          .putIfAbsent(consulta.mascotaId, () => <Consulta>[])
          .add(consulta);
    }

    final alertas = <Alerta>[];

    for (final entry in consultasPorMascota.entries) {
      final mascota = mascotas[entry.key];
      if (mascota == null || !mascota.isActive) continue;

      final propietario = propietarios[mascota.propietarioId];
      if (propietario == null || !propietario.estado) continue;

      final consultasMascota = entry.value;

      final carnetVacunacion = _construirCarnetVacunacion.call(
        consultas: consultasMascota,
        now: now,
        diasAnticipacion: config.anticipacionSanitariasDias,
      );
      for (final dosis in [
        ...carnetVacunacion.proximas,
        ...carnetVacunacion.vencidas,
      ]) {
        final alerta = _alertaDeVacunacion(
          dosis,
          mascota,
          propietario,
          clavesEnviadas,
        );
        if (alerta != null) alertas.add(alerta);
      }

      final carnetDesparasitacion = _construirCarnetDesparasitacion.call(
        consultas: consultasMascota,
        now: now,
        diasAnticipacion: config.anticipacionSanitariasDias,
      );
      for (final dosis in [
        ...carnetDesparasitacion.proximas,
        ...carnetDesparasitacion.vencidas,
      ]) {
        final alerta = _alertaDeDesparasitacion(
          dosis,
          mascota,
          propietario,
          clavesEnviadas,
        );
        if (alerta != null) alertas.add(alerta);
      }
    }

    return alertas;
  }

  Alerta? _alertaDeVacunacion(
    DosisVacuna dosis,
    Mascota mascota,
    Propietario propietario,
    Set<String> clavesEnviadas,
  ) {
    final fecha = dosis.proximaDosis;
    if (fecha == null) return null;

    final clave = '${TipoAlerta.vacunacion.name}:${mascota.id}:'
        '${dosis.clave}:${fecha.toIso8601String()}';
    // Retrocompatibilidad: antes las vacunas se deduplicaban sin el nombre.
    final claveLegacy = '${TipoAlerta.vacunacion.name}:${mascota.id}:'
        '${fecha.toIso8601String()}';
    if (clavesEnviadas.contains(clave) ||
        clavesEnviadas.contains(claveLegacy)) {
      return null;
    }

    return Alerta(
      clave: clave,
      tipo: TipoAlerta.vacunacion,
      mascotaId: mascota.id,
      mascotaNombre: mascota.nombre,
      propietarioId: propietario.id,
      propietarioNombre: propietario.nombre,
      fechaEvento: fecha,
      motivo: '${TipoAlerta.vacunacion.label}: ${dosis.nombre} '
          'de ${mascota.nombre}',
      vencida: dosis.estado == EstadoDosis.vencida,
      telefonoRaw: propietario.telefono,
    );
  }

  Alerta? _alertaDeDesparasitacion(
    DosisDesparasitacion dosis,
    Mascota mascota,
    Propietario propietario,
    Set<String> clavesEnviadas,
  ) {
    final fecha = dosis.proximaDosis;
    if (fecha == null) return null;

    final clave = '${TipoAlerta.desparasitacion.name}:${mascota.id}:'
        '${dosis.clave}:${fecha.toIso8601String()}';
    if (clavesEnviadas.contains(clave)) return null;

    final producto = dosis.nombre;
    final motivo = producto.toLowerCase() ==
            TipoAlerta.desparasitacion.label.toLowerCase()
        ? '${TipoAlerta.desparasitacion.label} de ${mascota.nombre}'
        : '${TipoAlerta.desparasitacion.label}: $producto de ${mascota.nombre}';

    return Alerta(
      clave: clave,
      tipo: TipoAlerta.desparasitacion,
      mascotaId: mascota.id,
      mascotaNombre: mascota.nombre,
      propietarioId: propietario.id,
      propietarioNombre: propietario.nombre,
      fechaEvento: fecha,
      motivo: motivo,
      vencida: dosis.estado == EstadoDosis.vencida,
      telefonoRaw: propietario.telefono,
    );
  }
}
