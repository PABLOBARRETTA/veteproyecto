import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_dashboard.dart';

/// Construye la serie mensual continua del dashboard (REQ-104/REQ-106).
///
/// Es puro y recibe las listas ya leídas para no repetir lecturas de Hive.
/// Genera un bucket por mes calendario del período, con ceros cuando no hay
/// registros, y devuelve los puntos en orden ascendente.
class ObtenerSerieMensualUseCase {
  const ObtenerSerieMensualUseCase();

  List<PuntoSerieMensual> call({
    required PeriodoReporte periodo,
    required List<Consulta> consultas,
    required List<Mascota> mascotas,
  }) {
    final buckets = <DateTime, _Contadores>{};
    var cursor = DateTime(periodo.inicio.year, periodo.inicio.month, 1);
    while (cursor.isBefore(periodo.fin)) {
      buckets[cursor] = _Contadores();
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }

    for (final consulta in consultas) {
      if (!consulta.activa) continue;
      if (!periodo.contiene(consulta.fechaConsulta)) continue;
      final mes = DateTime(
        consulta.fechaConsulta.year,
        consulta.fechaConsulta.month,
        1,
      );
      final contadores = buckets[mes];
      if (contadores != null) contadores.consultas++;
    }

    for (final mascota in mascotas) {
      if (!periodo.contiene(mascota.fechaAlta)) continue;
      final mes = DateTime(mascota.fechaAlta.year, mascota.fechaAlta.month, 1);
      final contadores = buckets[mes];
      if (contadores != null) contadores.pacientesNuevos++;
    }

    return buckets.entries
        .map(
          (entry) => PuntoSerieMensual(
            mes: entry.key,
            consultas: entry.value.consultas,
            pacientesNuevos: entry.value.pacientesNuevos,
          ),
        )
        .toList()
      ..sort((a, b) => a.mes.compareTo(b.mes));
  }
}

class _Contadores {
  int consultas = 0;
  int pacientesNuevos = 0;
}
