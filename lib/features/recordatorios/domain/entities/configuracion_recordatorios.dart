import 'package:meta/meta.dart';

@immutable
class ConfiguracionRecordatorios {
  static const int anticipacionTurnosHorasDefault = 48;
  static const int anticipacionSanitariasDiasDefault = 30;
  static const int anticipacionTurnosHorasMin = 1;
  static const int anticipacionTurnosHorasMax = 720;
  static const int anticipacionSanitariasDiasMin = 1;
  static const int anticipacionSanitariasDiasMax = 365;

  static const ConfiguracionRecordatorios porDefecto =
      ConfiguracionRecordatorios();

  final int anticipacionTurnosHoras;
  final int anticipacionSanitariasDias;
  final bool turnosActivos;
  final bool sanitariasActivas;

  const ConfiguracionRecordatorios({
    this.anticipacionTurnosHoras = anticipacionTurnosHorasDefault,
    this.anticipacionSanitariasDias = anticipacionSanitariasDiasDefault,
    this.turnosActivos = true,
    this.sanitariasActivas = true,
  });

  bool get anticipacionTurnosValida =>
      anticipacionTurnosHoras >= anticipacionTurnosHorasMin &&
      anticipacionTurnosHoras <= anticipacionTurnosHorasMax;

  bool get anticipacionSanitariasValida =>
      anticipacionSanitariasDias >= anticipacionSanitariasDiasMin &&
      anticipacionSanitariasDias <= anticipacionSanitariasDiasMax;

  bool get esValida => anticipacionTurnosValida && anticipacionSanitariasValida;

  ConfiguracionRecordatorios copyWith({
    int? anticipacionTurnosHoras,
    int? anticipacionSanitariasDias,
    bool? turnosActivos,
    bool? sanitariasActivas,
  }) {
    return ConfiguracionRecordatorios(
      anticipacionTurnosHoras:
          anticipacionTurnosHoras ?? this.anticipacionTurnosHoras,
      anticipacionSanitariasDias:
          anticipacionSanitariasDias ?? this.anticipacionSanitariasDias,
      turnosActivos: turnosActivos ?? this.turnosActivos,
      sanitariasActivas: sanitariasActivas ?? this.sanitariasActivas,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ConfiguracionRecordatorios &&
        other.anticipacionTurnosHoras == anticipacionTurnosHoras &&
        other.anticipacionSanitariasDias == anticipacionSanitariasDias &&
        other.turnosActivos == turnosActivos &&
        other.sanitariasActivas == sanitariasActivas;
  }

  @override
  int get hashCode => Object.hash(
        anticipacionTurnosHoras,
        anticipacionSanitariasDias,
        turnosActivos,
        sanitariasActivas,
      );
}
