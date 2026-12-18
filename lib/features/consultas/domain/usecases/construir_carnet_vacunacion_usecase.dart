import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/models/dosis_vacuna.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/calcular_estado_dosis_usecase.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/seleccionar_vigentes_sanitarios.dart';

/// Construye el carnet de vacunación de una mascota a partir de sus consultas
class ConstruirCarnetVacunacionUseCase {
  const ConstruirCarnetVacunacionUseCase({
    CalcularEstadoDosisUseCase calcularEstado =
        const CalcularEstadoDosisUseCase(),
  }) : _calcularEstado = calcularEstado;

  final CalcularEstadoDosisUseCase _calcularEstado;

  CarnetVacunacion call({
    required List<Consulta> consultas,
    required DateTime now,
    required int diasAnticipacion,
  }) {
    final vigentes = seleccionarVigentesSanitarios(
      consultas: consultas,
      tipo: TipoEvento.vacunacion,
      nombreDe: _nombreDe,
      fechaVencimientoDe: (consulta) => consulta.fechaVencimientoVacuna,
    );

    final aplicadas = <DosisVacuna>[];
    final proximas = <DosisVacuna>[];
    final vencidas = <DosisVacuna>[];
    final sinFecha = <DosisVacuna>[];

    for (final vigente in vigentes) {
      final consulta = vigente.consulta;
      final proximaDosis = consulta.fechaVencimientoVacuna;
      final estado = _calcularEstado(
        proximaDosis: proximaDosis,
        now: now,
        diasAnticipacion: diasAnticipacion,
      );

      final dosis = DosisVacuna(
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

    return CarnetVacunacion(
      aplicadas: aplicadas,
      proximas: proximas,
      vencidas: vencidas,
      sinFecha: sinFecha,
    );
  }

  String _nombreDe(Consulta consulta) {
    final nombre = consulta.nombreVacuna?.trim();
    if (nombre != null && nombre.isNotEmpty) {
      return nombre;
    }
    return consulta.motivo.trim();
  }

  void _ordenarPorFechaDesc(List<DosisVacuna> dosis) {
    dosis.sort((a, b) => b.fechaAplicacion.compareTo(a.fechaAplicacion));
  }
}
