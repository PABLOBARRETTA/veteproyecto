import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';

/// Consulta vigente para una identidad sanitaria (vacuna o producto).
class ConsultaVigenteSanitaria {
  /// Consulta que define el vencimiento vigente.
  final Consulta consulta;

  /// Nombre visible (`nombre/campo ?? motivo`, sin espacios extremos).
  final String nombre;

  /// Identidad normalizada usada para agrupar y deduplicar.
  final String clave;

  const ConsultaVigenteSanitaria({
    required this.consulta,
    required this.nombre,
    required this.clave,
  });
}

/// Selecciona, para [tipo], la consulta con el vencimiento vigente por nombre
/// normalizado: la fecha de refuerzo más lejana entre las aplicaciones activas.
///
/// Es la regla compartida por los carnets (vacunación/desparasitación) y el
/// cálculo de alertas, para que no existan divergencias en las fechas de
/// refuerzo entre la UI y los recordatorios. Ante empate (o cuando ninguna
/// tiene fecha) se elige la aplicación más reciente.
List<ConsultaVigenteSanitaria> seleccionarVigentesSanitarios({
  required List<Consulta> consultas,
  required TipoEvento tipo,
  required String Function(Consulta consulta) nombreDe,
  required DateTime? Function(Consulta consulta) fechaVencimientoDe,
}) {
  final vigentes = <String, ConsultaVigenteSanitaria>{};

  for (final consulta in consultas) {
    if (!consulta.activa) continue;
    if (consulta.tipoEvento != tipo) continue;

    final nombre = nombreDe(consulta);
    final clave = nombre.toLowerCase();
    final actual = vigentes[clave];
    if (actual == null ||
        _esVigente(consulta, actual.consulta, fechaVencimientoDe)) {
      vigentes[clave] = ConsultaVigenteSanitaria(
        consulta: consulta,
        nombre: nombre,
        clave: clave,
      );
    }
  }

  return vigentes.values.toList();
}

bool _esVigente(
  Consulta candidata,
  Consulta actual,
  DateTime? Function(Consulta consulta) fechaVencimientoDe,
) {
  final fechaCandidata = fechaVencimientoDe(candidata);
  final fechaActual = fechaVencimientoDe(actual);

  if (fechaCandidata != null && fechaActual == null) return true;
  if (fechaCandidata == null && fechaActual != null) return false;
  if (fechaCandidata != null && fechaActual != null) {
    final porVencimiento = fechaCandidata.compareTo(fechaActual);
    if (porVencimiento != 0) return porVencimiento > 0;
  }

  final porFecha = candidata.fechaConsulta.compareTo(actual.fechaConsulta);
  if (porFecha != 0) return porFecha > 0;
  return candidata.fechaAlta.isAfter(actual.fechaAlta);
}
