import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';

/// Propuesta de promoción de lista de espera (04-design.md §6.5, ADR-2).
///
/// Objeto de capa de aplicación, NO persistido: vive únicamente en memoria /
/// estado de Riverpod (`promocionPropuestaProvider`) para que el operador
/// decida explícitamente. Nunca se confirma sola (REQ-006/REQ-007).
class PromocionPropuesta {
  /// El turno recién cancelado (define el hueco horario libre).
  final Turno turnoLiberado;

  /// Candidatos en orden FIFO por `fechaSolicitud` ASC, filtrados por
  /// `veterinarioId` (match exacto o `null` = sin preferencia).
  final List<ListaEsperaEntry> candidatos;

  final DateTime generadaEn;

  PromocionPropuesta({
    required this.turnoLiberado,
    required this.candidatos,
    required this.generadaEn,
  });
}
