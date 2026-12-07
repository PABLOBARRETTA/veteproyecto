import 'package:meta/meta.dart';

/// Períodos predefinidos disponibles en el dashboard de reportes.
enum PresetPeriodo {
  mesActual,
  ultimos3Meses,
  ultimos6Meses,
  ultimos12Meses,
  personalizado,
}

/// Value object que representa un período de reporte semiabierto `[inicio, fin)`.
///
/// Convención central del feature: una fecha `f` pertenece al período si
/// `inicio <= f < fin`. `fin` es exclusivo y se normaliza al inicio del día
/// siguiente al último día incluido (REQ-101).
@immutable
class PeriodoReporte {
  /// Inicio inclusivo, normalizado a las 00:00.
  final DateTime inicio;

  /// Fin exclusivo, normalizado a las 00:00.
  final DateTime fin;

  /// Preset que originó el período.
  final PresetPeriodo preset;

  /// Etiqueta legible para mostrar en la UI.
  final String etiqueta;

  const PeriodoReporte({
    required this.inicio,
    required this.fin,
    required this.preset,
    required this.etiqueta,
  });

  /// Período del mes calendario actual: `[primer día, primer día del mes siguiente)`.
  factory PeriodoReporte.mesActual({DateTime? ahora}) {
    final ref = ahora ?? DateTime.now();
    final inicio = DateTime(ref.year, ref.month, 1);
    final fin = DateTime(ref.year, ref.month + 1, 1);
    return PeriodoReporte(
      inicio: inicio,
      fin: fin,
      preset: PresetPeriodo.mesActual,
      etiqueta: 'Mes actual',
    );
  }

  /// Período de los últimos [meses] meses calendario, incluyendo el actual.
  ///
  /// Solo se admiten los presets 3, 6 y 12 (REQ-101).
  factory PeriodoReporte.ultimosMeses(int meses, {DateTime? ahora}) {
    final preset = _presetParaMeses(meses);
    final ref = ahora ?? DateTime.now();
    final fin = DateTime(ref.year, ref.month + 1, 1);
    final inicio = DateTime(ref.year, ref.month - (meses - 1), 1);
    return PeriodoReporte(
      inicio: inicio,
      fin: fin,
      preset: preset,
      etiqueta: 'Últimos $meses meses',
    );
  }

  /// Período personalizado normalizado a días completos.
  ///
  /// [inicio] y [finInclusivo] se recortan a fecha (00:00). El fin resultante
  /// es el día siguiente a [finInclusivo] a las 00:00. Lanza [ArgumentError]
  /// si [finInclusivo] es anterior a [inicio] (REQ-101, rango inválido).
  factory PeriodoReporte.personalizado(DateTime inicio, DateTime finInclusivo) {
    final inicioDia = DateTime(inicio.year, inicio.month, inicio.day);
    final finDia = DateTime(finInclusivo.year, finInclusivo.month, finInclusivo.day);
    if (finDia.isBefore(inicioDia)) {
      throw ArgumentError(
        'La fecha final no puede ser anterior a la fecha inicial',
      );
    }
    final fin = DateTime(finDia.year, finDia.month, finDia.day + 1);
    return PeriodoReporte(
      inicio: inicioDia,
      fin: fin,
      preset: PresetPeriodo.personalizado,
      etiqueta: '${_formatearFecha(inicioDia)} - ${_formatearFecha(finDia)}',
    );
  }

  /// Indica si [fecha] cae dentro del intervalo semiabierto `[inicio, fin)`.
  bool contiene(DateTime fecha) =>
      !fecha.isBefore(inicio) && fecha.isBefore(fin);

  static PresetPeriodo _presetParaMeses(int meses) {
    switch (meses) {
      case 3:
        return PresetPeriodo.ultimos3Meses;
      case 6:
        return PresetPeriodo.ultimos6Meses;
      case 12:
        return PresetPeriodo.ultimos12Meses;
      default:
        throw ArgumentError.value(
          meses,
          'meses',
          'Solo se admiten los períodos de 3, 6 o 12 meses',
        );
    }
  }

  static String _formatearFecha(DateTime fecha) {
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    return '$dia/$mes/${fecha.year}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PeriodoReporte &&
        other.inicio == inicio &&
        other.fin == fin &&
        other.preset == preset &&
        other.etiqueta == etiqueta;
  }

  @override
  int get hashCode => Object.hash(inicio, fin, preset, etiqueta);

  @override
  String toString() {
    return 'PeriodoReporte(inicio: $inicio, fin: $fin, '
        'preset: ${preset.name}, etiqueta: $etiqueta)';
  }
}
