import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';

/// Calcula el estado de una dosis a partir de su próxima fecha
class CalcularEstadoDosisUseCase {
  const CalcularEstadoDosisUseCase();

  /// Reglas:
  /// - `proximaDosis == null` → [EstadoDosis.sinFecha]
  /// - `proximaDosis < hoy` → [EstadoDosis.vencida]
  /// - `proximaDosis <= hoy + diasAnticipacion` → [EstadoDosis.proxima]
  /// - resto → [EstadoDosis.alDia]
  EstadoDosis call({
    required DateTime? proximaDosis,
    required DateTime now,
    required int diasAnticipacion,
  }) {
    if (proximaDosis == null) {
      return EstadoDosis.sinFecha;
    }

    final hoy = DateTime(now.year, now.month, now.day);
    final objetivo = DateTime(
      proximaDosis.year,
      proximaDosis.month,
      proximaDosis.day,
    );

    if (objetivo.isBefore(hoy)) {
      return EstadoDosis.vencida;
    }

    final limite = hoy.add(Duration(days: diasAnticipacion));
    if (!objetivo.isAfter(limite)) {
      return EstadoDosis.proxima;
    }

    return EstadoDosis.alDia;
  }
}
