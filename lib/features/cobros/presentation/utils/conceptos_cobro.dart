import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';

import '../../domain/entities/orden_cobro_item.dart';
import '../../domain/entities/tipo_concepto_cobro.dart';

/// Conceptos que se precargan al generar un cobro desde una consulta.
List<OrdenCobroItem> conceptosDesdeConsulta(Consulta consulta) {
  final conceptos = <OrdenCobroItem>[
    OrdenCobroItem(
      tipo: TipoConceptoCobro.honorarios,
      descripcion: 'Honorarios - ${consulta.motivo}',
    ),
  ];

  if (consulta.tipoEvento == TipoEvento.vacunacion) {
    final vacuna = consulta.nombreVacuna?.trim();
    conceptos.add(
      OrdenCobroItem(
        tipo: TipoConceptoCobro.vacunas,
        descripcion:
            vacuna == null || vacuna.isEmpty ? 'Vacunación' : 'Vacuna $vacuna',
      ),
    );
  }

  return conceptos;
}

/// Conceptos que se precargan al generar un cobro desde un turno.
List<OrdenCobroItem> conceptosDesdeTurno(Turno turno) {
  return [
    OrdenCobroItem(
      tipo: TipoConceptoCobro.honorarios,
      descripcion: 'Honorarios - ${turno.motivo}',
    ),
  ];
}
