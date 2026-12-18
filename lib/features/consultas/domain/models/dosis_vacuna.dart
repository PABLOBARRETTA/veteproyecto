import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';

/// Dosis aplicada de una vacuna, derivada de una [Consulta] de vacunación
class DosisVacuna {
  /// Nombre visible de la vacuna (`nombreVacuna ?? motivo`, sin espacios extremos)
  final String nombre;

  /// Identidad normalizada usada para agrupar y deduplicar
  final String clave;

  /// Fecha en que se aplicó la dosis
  final DateTime fechaAplicacion;

  /// Fecha de la próxima dosis, si fue registrada
  final DateTime? proximaDosis;

  /// Estado calculado de la dosis
  final EstadoDosis estado;

  /// Consulta de origen sobre la que se construyó esta dosis
  final Consulta origen;

  const DosisVacuna({
    required this.nombre,
    required this.clave,
    required this.fechaAplicacion,
    required this.proximaDosis,
    required this.estado,
    required this.origen,
  });
}

/// Carnet de vacunación de una mascota, con las dosis agrupadas por estado
class CarnetVacunacion {
  /// Dosis al día (próxima aplicación fuera de la ventana)
  final List<DosisVacuna> aplicadas;

  /// Dosis con próxima aplicación dentro de la ventana de anticipación
  final List<DosisVacuna> proximas;

  /// Dosis cuya próxima aplicación ya venció
  final List<DosisVacuna> vencidas;

  /// Vacunaciones sin próxima dosis registrada
  final List<DosisVacuna> sinFecha;

  const CarnetVacunacion({
    this.aplicadas = const [],
    this.proximas = const [],
    this.vencidas = const [],
    this.sinFecha = const [],
  });

  /// Indica si el carnet no tiene ninguna dosis registrada
  bool get isEmpty =>
      aplicadas.isEmpty &&
      proximas.isEmpty &&
      vencidas.isEmpty &&
      sinFecha.isEmpty;

  /// Indica si el carnet tiene al menos una dosis registrada
  bool get isNotEmpty => !isEmpty;
}
