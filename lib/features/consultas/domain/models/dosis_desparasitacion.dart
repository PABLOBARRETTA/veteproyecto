import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';

/// Dosis aplicada de un desparasitante, derivada de una [Consulta].
class DosisDesparasitacion {
  /// Nombre visible del producto (`productoDesparasitante ?? motivo`).
  final String nombre;

  /// Identidad normalizada usada para agrupar y deduplicar.
  final String clave;

  /// Fecha en que se aplicó la dosis.
  final DateTime fechaAplicacion;

  /// Fecha del próximo refuerzo, si fue registrada.
  final DateTime? proximaDosis;

  /// Estado calculado de la dosis.
  final EstadoDosis estado;

  /// Consulta de origen sobre la que se construyó esta dosis.
  final Consulta origen;

  const DosisDesparasitacion({
    required this.nombre,
    required this.clave,
    required this.fechaAplicacion,
    required this.proximaDosis,
    required this.estado,
    required this.origen,
  });
}

/// Carnet de desparasitaciones de una mascota, agrupado por estado.
class CarnetDesparasitacion {
  /// Dosis al día (próximo refuerzo fuera de la ventana).
  final List<DosisDesparasitacion> aplicadas;

  /// Refuerzos dentro de la ventana de anticipación.
  final List<DosisDesparasitacion> proximas;

  /// Refuerzos cuya fecha ya venció.
  final List<DosisDesparasitacion> vencidas;

  /// Desparasitaciones sin refuerzo registrado.
  final List<DosisDesparasitacion> sinFecha;

  const CarnetDesparasitacion({
    this.aplicadas = const [],
    this.proximas = const [],
    this.vencidas = const [],
    this.sinFecha = const [],
  });

  /// Indica si el carnet no tiene ninguna dosis registrada.
  bool get isEmpty =>
      aplicadas.isEmpty &&
      proximas.isEmpty &&
      vencidas.isEmpty &&
      sinFecha.isEmpty;

  /// Indica si el carnet tiene al menos una dosis registrada.
  bool get isNotEmpty => !isEmpty;
}
