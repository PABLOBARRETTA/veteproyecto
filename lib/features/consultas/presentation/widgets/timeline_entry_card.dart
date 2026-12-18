import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/core/ui/widgets/vete_chip.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/calcular_estado_dosis_usecase.dart';
import 'package:veteproyecto/features/consultas/presentation/extensions/tipo_evento_x.dart';
import 'package:veteproyecto/features/consultas/presentation/widgets/estado_dosis_badge.dart';

class TimelineEntryCard extends StatelessWidget {
  /// Ventana de anticipación usada para el estado de dosis cuando el evento
  /// es una vacunación.
  static const int diasAnticipacionDefault = 30;

  static const CalcularEstadoDosisUseCase _calcularEstado =
      CalcularEstadoDosisUseCase();

  final Consulta consulta;
  final VoidCallback onTap;

  /// Nombre legible del veterinario resuelto por el contenedor. Si es null cae
  /// al valor almacenado en [Consulta.veterinario] para mantener compatibilidad.
  final String? veterinarioNombre;

  /// Fecha de referencia para calcular el estado de la dosis. Inyectable en
  /// tests; en producción se usa [DateTime.now].
  final DateTime? now;

  /// Días de anticipación para marcar una dosis como `próxima`.
  final int diasAnticipacion;

  const TimelineEntryCard({
    super.key,
    required this.consulta,
    required this.onTap,
    this.veterinarioNombre,
    this.now,
    this.diasAnticipacion = diasAnticipacionDefault,
  });

  bool get _esVacunacion => consulta.tipoEvento == TipoEvento.vacunacion;

  /// `nombreVacuna ?? motivo`, con trim; cae al motivo si el nombre está vacío.
  String get _titulo {
    if (_esVacunacion) {
      final nombre = consulta.nombreVacuna?.trim();
      if (nombre != null && nombre.isNotEmpty) return nombre;
    }
    return consulta.motivo;
  }

  EstadoDosis _estadoDosis() {
    return _calcularEstado(
      proximaDosis: consulta.fechaVencimientoVacuna,
      now: now ?? DateTime.now(),
      diasAnticipacion: diasAnticipacion,
    );
  }

  ChipType _chipType() {
    switch (consulta.estado) {
      case ConsultaEstado.pendiente:
        return ChipType.warning;
      case ConsultaEstado.enCurso:
        return ChipType.info;
      case ConsultaEstado.finalizada:
        return ChipType.success;
    }
  }

  String _chipLabel() {
    switch (consulta.estado) {
      case ConsultaEstado.pendiente:
        return 'Pendiente';
      case ConsultaEstado.enCurso:
        return 'En Curso';
      case ConsultaEstado.finalizada:
        return 'Finalizada';
    }
  }

  String _formatDate(DateTime date) {
    try {
      return DateFormat('dd MMM yyyy', 'es').format(date);
    } catch (_) {
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: VeteCard(
        padding: const EdgeInsets.all(VeteSpacing.lg),
        margin: const EdgeInsets.only(bottom: VeteSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatDate(consulta.fechaConsulta),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Row(
                  children: [
                    _TipoEventoBadge(tipo: consulta.tipoEvento),
                    const SizedBox(width: VeteSpacing.xs),
                    VeteChip(label: _chipLabel(), type: _chipType()),
                  ],
                ),
              ],
            ),
            const SizedBox(height: VeteSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _titulo,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                if (_esVacunacion) ...[
                  const SizedBox(width: VeteSpacing.sm),
                  EstadoDosisBadge(estado: _estadoDosis()),
                ],
              ],
            ),
            Text(
              veterinarioNombre ?? consulta.veterinario,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (consulta.diagnostico != null) ...[
              const SizedBox(height: VeteSpacing.xs),
              Text(
                consulta.diagnostico!.length > 80
                    ? '${consulta.diagnostico!.substring(0, 80)}...'
                    : consulta.diagnostico!,
              ),
            ],
            if (consulta.adjuntos.isNotEmpty) ...[
              const SizedBox(height: VeteSpacing.xs),
              Row(
                children: [
                  const Icon(Icons.attach_file, size: 16),
                  const SizedBox(width: VeteSpacing.xs),
                  Text('${consulta.adjuntos.length} adjunto(s)'),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Badge outline del tipo de evento clínico (REQ-021: el timeline muestra
/// el tipo como badge coloreado).
class _TipoEventoBadge extends StatelessWidget {
  final TipoEvento tipo;

  const _TipoEventoBadge({required this.tipo});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    final color = tipo.color(colors);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: VeteSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(VeteRadii.sm),
        border: Border.all(color: color),
      ),
      child: Text(
        tipo.label,
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
