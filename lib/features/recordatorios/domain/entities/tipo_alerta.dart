enum TipoAlerta { turno, vacunacion, desparasitacion }

extension TipoAlertaExtension on TipoAlerta {
  String get label {
    switch (this) {
      case TipoAlerta.turno:
        return 'Turno';
      case TipoAlerta.vacunacion:
        return 'Vacunación';
      case TipoAlerta.desparasitacion:
        return 'Desparasitación';
    }
  }

  String toJson() => name;

  static TipoAlerta fromJson(String json) {
    for (final tipo in TipoAlerta.values) {
      if (tipo.name == json) return tipo;
    }
    throw ArgumentError('Tipo de alerta inválido: $json');
  }
}
