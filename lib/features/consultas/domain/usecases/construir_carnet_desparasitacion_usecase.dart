import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/models/dosis_desparasitacion.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/calcular_estado_dosis_usecase.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/seleccionar_vigentes_sanitarios.dart';

/// Construye el carnet de desparasitaciones de una mascota.
///
/// Agrupa por producto/desparasitante (no solo por mascota) y usa la misma
/// regla de vencimiento vigente que el carnet de vacunación y las alertas.
class ConstruirCarnetDesparasitacionUseCase {
  const ConstruirCarnetDesparasitacionUseCase({
    CalcularEstadoDosisUseCase calcularEstado =
        const CalcularEstadoDosisUseCase(),
  }) : _calcularEstado = calcularEstado;

  final CalcularEstadoDosisUseCase _calcularEstado;

  CarnetDesparasitacion call({
    required List<Consulta> consultas,
    required DateTime now,
    required int diasAnticipacion,
  }) {
    final vigentes = seleccionarVigentesSanitarios(
      consultas: consultas,
      tipo: TipoEvento.desparasitacion,
      nombreDe: _nombreDe,
      fechaVencimientoDe: (consulta) =>
          consulta.fechaVencimientoDesparasitacion,
    );

    final aplicadas = <DosisDesparasitacion>[];
    final proximas = <DosisDesparasitacion>[];
    final vencidas = <DosisDesparasitacion>[];
    final sinFecha = <DosisDesparasitacion>[];

    for (final vigente in vigentes) {
      final consulta = vigente.consulta;
      final proximaDosis = consulta.fechaVencimientoDesparasitacion;
      final estado = _calcularEstado(
        proximaDosis: proximaDosis,
        now: now,
        diasAnticipacion: diasAnticipacion,
      );

      final dosis = DosisDesparasitacion(
        nombre: vigente.nombre,
        clave: vigente.clave,
        fechaAplicacion: consulta.fechaConsulta,
        proximaDosis: proximaDosis,
        estado: estado,
        origen: consulta,
      );

      switch (estado) {
        case EstadoDosis.alDia:
          aplicadas.add(dosis);
        case EstadoDosis.proxima:
          proximas.add(dosis);
        case EstadoDosis.vencida:
          vencidas.add(dosis);
        case EstadoDosis.sinFecha:
          sinFecha.add(dosis);
      }
    }

    _ordenarPorFechaDesc(aplicadas);
    _ordenarPorFechaDesc(proximas);
    _ordenarPorFechaDesc(vencidas);
    _ordenarPorFechaDesc(sinFecha);

    return CarnetDesparasitacion(
      aplicadas: aplicadas,
      proximas: proximas,
      vencidas: vencidas,
      sinFecha: sinFecha,
    );
  }

  String _nombreDe(Consulta consulta) {
    final producto = consulta.productoDesparasitante?.trim();
    if (producto != null && producto.isNotEmpty) {
      return producto;
    }
    return consulta.motivo.trim();
  }

  void _ordenarPorFechaDesc(List<DosisDesparasitacion> dosis) {
    dosis.sort((a, b) => b.fechaAplicacion.compareTo(a.fechaAplicacion));
  }
}
