import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/core/ui/widgets/vete_chip.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';

class TimelineEntryCard extends StatelessWidget {
  final Consulta consulta;
  final VoidCallback onTap;

  const TimelineEntryCard({
    super.key,
    required this.consulta,
    required this.onTap,
  });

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
                VeteChip(label: _chipLabel(), type: _chipType()),
              ],
            ),
            const SizedBox(height: VeteSpacing.sm),
            Text(
              consulta.motivo,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              consulta.veterinario,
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
