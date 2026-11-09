/// Estados posibles de una entrada en lista de espera.
enum ListaEsperaEstado { esperando, promovida, cancelada }

/// Extension methods para ListaEsperaEstado
extension ListaEsperaEstadoExtension on ListaEsperaEstado {
  /// Serializa el enum a string para persistencia
  String toJson() => name;

  /// Deserializa string a enum
  static ListaEsperaEstado fromJson(String json) {
    switch (json) {
      case 'esperando':
        return ListaEsperaEstado.esperando;
      case 'promovida':
        return ListaEsperaEstado.promovida;
      case 'cancelada':
        return ListaEsperaEstado.cancelada;
      default:
        throw ArgumentError('Estado de lista de espera inválido: $json');
    }
  }
}
