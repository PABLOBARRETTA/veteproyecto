import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/models/dosis_vacuna.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/calcular_estado_dosis_usecase.dart';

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
    final ultimasPorVacuna = <String, Consulta>{};

    for (final consulta in consultas) {
      if (!consulta.activa) continue;
      if (consulta.tipoEvento != TipoEvento.vacunacion) continue;

      final clave = _normalizar(_nombreDe(consulta));
      final actual = ultimasPorVacuna[clave];
      if (actual == null || _esMasReciente(consulta, actual)) {
        ultimasPorVacuna[clave] = consulta;
      }
    }

    final aplicadas = <DosisVacuna>[];
    final proximas = <DosisVacuna>[];
    final vencidas = <DosisVacuna>[];
    final sinFecha = <DosisVacuna>[];

    for (final consulta in ultimasPorVacuna.values) {
      final proximaDosis = consulta.fechaVencimientoVacuna;
      final estado = _calcularEstado(
        proximaDosis: proximaDosis,
        now: now,
        diasAnticipacion: diasAnticipacion,
      );

      final dosis = DosisVacuna(
        nombre: _nombreDe(consulta),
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

  String _normalizar(String nombre) => nombre.toLowerCase();

  bool _esMasReciente(Consulta candidata, Consulta actual) {
    final porFecha = candidata.fechaConsulta.compareTo(actual.fechaConsulta);
    if (porFecha != 0) return porFecha > 0;
    return candidata.fechaAlta.isAfter(actual.fechaAlta);
  }

  void _ordenarPorFechaDesc(List<DosisVacuna> dosis) {
    dosis.sort((a, b) => b.fechaAplicacion.compareTo(a.fechaAplicacion));
  }
}
