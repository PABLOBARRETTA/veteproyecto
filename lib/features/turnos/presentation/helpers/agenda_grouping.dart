import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';

/// Vista diaria: turnos de [fecha] agrupados por hora del día (0-23).
/// Filtra turnos cuya fechaHoraInicio cae en el mismo día calendario que [fecha].
Map<int, List<Turno>> groupTurnosByHora(DateTime fecha, List<Turno> turnos) {
  final filtrados = turnos.where((t) =>
      t.fechaHoraInicio.year == fecha.year &&
      t.fechaHoraInicio.month == fecha.month &&
      t.fechaHoraInicio.day == fecha.day);

  final grupos = <int, List<Turno>>{};
  for (final turno in filtrados) {
    grupos.putIfAbsent(turno.fechaHoraInicio.hour, () => []).add(turno);
  }
  for (final lista in grupos.values) {
    lista.sort((a, b) => a.fechaHoraInicio.compareTo(b.fechaHoraInicio));
  }
  return grupos;
}

/// Vista semanal/mensual: agrupa [turnos] por día calendario (fecha sin hora),
/// usable tanto para semana como para mes — el caller decide el rango al
/// consultar turnosByRangoFechaProvider, esta función solo reagrupa en memoria.
Map<DateTime, List<Turno>> groupTurnosByDia(List<Turno> turnos) {
  final grupos = <DateTime, List<Turno>>{};
  for (final turno in turnos) {
    final inicio = turno.fechaHoraInicio;
    final key = DateTime(inicio.year, inicio.month, inicio.day);
    grupos.putIfAbsent(key, () => []).add(turno);
  }
  for (final lista in grupos.values) {
    lista.sort((a, b) => a.fechaHoraInicio.compareTo(b.fechaHoraInicio));
  }
  return grupos;
}
