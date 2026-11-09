import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/presentation/widgets/vete_file_picker.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_form_page.dart';

/// Vista de solo lectura de una consulta (REQ-017).
class ConsultaDetailPage extends ConsumerWidget {
  final String consultaId;

  const ConsultaDetailPage({super.key, required this.consultaId});

  String _formatDate(DateTime date) {
    try {
      return DateFormat('dd MMM yyyy', 'es').format(date);
    } catch (_) {
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consultaAsync = ref.watch(consultaDetailProvider(consultaId));

    return Scaffold(
      appBar: const VeteAppBar(title: 'Detalle de Consulta'),
      body: consultaAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (consulta) {
          if (consulta == null) {
            return const Center(child: Text('Consulta no encontrada'));
          }
          return _ConsultaDetailBody(
            consulta: consulta,
            formatDate: _formatDate,
          );
        },
      ),
    );
  }
}

class _ConsultaDetailBody extends StatelessWidget {
  final Consulta consulta;
  final String Function(DateTime) formatDate;

  const _ConsultaDetailBody({required this.consulta, required this.formatDate});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(VeteSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VeteCard(
            padding: const EdgeInsets.all(VeteSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Información General',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: VeteSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: _Field(label: 'Motivo', value: consulta.motivo),
                    ),
                    Chip(
                      key: const Key('estado_chip'),
                      backgroundColor: consulta.estado.color(colors),
                      label: Text(
                        consulta.estado.label,
                        style: TextStyle(color: colors.onPrimary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: VeteSpacing.md),
                _Field(
                  label: 'Fecha de Consulta',
                  value: formatDate(consulta.fechaConsulta),
                ),
                const SizedBox(height: VeteSpacing.md),
                _Field(
                  label: 'Veterinario a Cargo',
                  value: consulta.veterinario,
                ),
              ],
            ),
          ),
          const SizedBox(height: VeteSpacing.lg),
          VeteCard(
            padding: const EdgeInsets.all(VeteSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Detalles Clínicos',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: VeteSpacing.md),
                _Field(label: 'Síntomas', value: consulta.sintomas ?? '-'),
                const SizedBox(height: VeteSpacing.md),
                _Field(
                    label: 'Diagnóstico', value: consulta.diagnostico ?? '-'),
                const SizedBox(height: VeteSpacing.md),
                _Field(
                    label: 'Tratamiento', value: consulta.tratamiento ?? '-'),
                const SizedBox(height: VeteSpacing.md),
                _Field(
                    label: 'Observaciones',
                    value: consulta.observaciones ?? '-'),
                const SizedBox(height: VeteSpacing.md),
                _Field(
                  label: 'Próxima Cita',
                  value: consulta.proximaCita != null
                      ? formatDate(consulta.proximaCita!)
                      : '-',
                ),
              ],
            ),
          ),
          const SizedBox(height: VeteSpacing.lg),
          VeteCard(
            padding: const EdgeInsets.all(VeteSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Adjuntos',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: VeteSpacing.md),
                if (consulta.adjuntos.isEmpty)
                  const Text('Sin adjuntos')
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: VeteSpacing.sm,
                      mainAxisSpacing: VeteSpacing.sm,
                      childAspectRatio: 1.0,
                    ),
                    itemCount: consulta.adjuntos.length,
                    itemBuilder: (context, index) {
                      final base64 = consulta.adjuntos[index];
                      return FilePreviewCard(
                        file: AttachmentFile(
                          base64Data: base64,
                          filename: 'adjunto',
                          type: AttachmentType.image,
                          sizeBytes: base64.length,
                          uploadedAt: consulta.fechaAlta,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: VeteSpacing.xl),
          ElevatedButton.icon(
            key: const Key('btn_editar'),
            icon: const Icon(Icons.edit),
            label: const Text('Editar'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ConsultaFormPage(
                    mascotaId: consulta.mascotaId,
                    existingConsulta: consulta,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String value;

  const _Field({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(value, style: Theme.of(context).textTheme.bodyLarge),
      ],
    );
  }
}
