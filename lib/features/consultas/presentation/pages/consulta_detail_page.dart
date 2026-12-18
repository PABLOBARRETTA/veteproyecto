import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/presentation/widgets/vete_file_picker.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/features/cobros/presentation/pages/cobro_page.dart';
import 'package:veteproyecto/features/cobros/presentation/utils/conceptos_cobro.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_form_page.dart';
import 'package:veteproyecto/features/consultas/presentation/utils/veterinario_nombre.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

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
    final nombresVeterinarios = ref.watch(nombresVeterinariosProvider);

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
            veterinarioNombre:
                resolverNombreVeterinario(consulta, nombresVeterinarios),
            formatDate: _formatDate,
          );
        },
      ),
    );
  }
}

class _ConsultaDetailBody extends StatelessWidget {
  final Consulta consulta;
  final String veterinarioNombre;
  final String Function(DateTime) formatDate;

  const _ConsultaDetailBody({
    required this.consulta,
    required this.veterinarioNombre,
    required this.formatDate,
  });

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
                  value: veterinarioNombre,
                ),
                if (consulta.veterinarioMatricula != null &&
                    consulta.veterinarioMatricula!.trim().isNotEmpty) ...[
                  const SizedBox(height: VeteSpacing.md),
                  _Field(
                    label: 'Matrícula',
                    value: consulta.veterinarioMatricula!.trim(),
                  ),
                ],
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
          if (consulta.tipoEvento != TipoEvento.consultaGeneral) ...[
            const SizedBox(height: VeteSpacing.lg),
            _EventoCondicionalCard(
              consulta: consulta,
              formatDate: formatDate,
            ),
          ],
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
                      return FilePreviewCard(
                        file: AttachmentFile.fromUrl(
                          consulta.adjuntos[index],
                          uploadedAt: consulta.fechaAlta,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: VeteSpacing.xl),
          FilledButton.icon(
            key: const Key('btn_cobrar_consulta'),
            icon: const Icon(Icons.payments_outlined),
            label: const Text('Cobrar Consulta'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CobroPage(
                    mascotaId: consulta.mascotaId,
                    consultaId: consulta.id,
                    titulo: 'Cobro de consulta',
                    conceptosIniciales: conceptosDesdeConsulta(consulta),
                  ),
                ),
              );
            },
          ),
          Builder(
            builder: (context) {
              return Consumer(
                builder: (context, ref, _) {
                  final puedeEditar = ref.watch(puedeProvider(Permiso.historiaClinicaEditar));
                  if (!puedeEditar) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: VeteSpacing.md),
                    child: ElevatedButton.icon(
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
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Campos condicionales según el tipo de evento clínico.
class _EventoCondicionalCard extends StatelessWidget {
  final Consulta consulta;
  final String Function(DateTime) formatDate;

  const _EventoCondicionalCard({
    required this.consulta,
    required this.formatDate,
  });

  @override
  Widget build(BuildContext context) {
    final fields = <Widget>[];

    switch (consulta.tipoEvento) {
      case TipoEvento.vacunacion:
        fields.addAll([
          _Field(label: 'Vacuna', value: consulta.nombreVacuna ?? '-'),
          const SizedBox(height: VeteSpacing.md),
          _Field(label: 'Lote', value: consulta.loteVacuna ?? '-'),
          const SizedBox(height: VeteSpacing.md),
          _Field(
            label: 'Vencimiento / Próxima dosis',
            value: consulta.fechaVencimientoVacuna != null
                ? formatDate(consulta.fechaVencimientoVacuna!)
                : '-',
          ),
        ]);
      case TipoEvento.desparasitacion:
        fields.addAll([
          _Field(
            label: 'Producto desparasitante',
            value: consulta.productoDesparasitante ?? '-',
          ),
          const SizedBox(height: VeteSpacing.md),
          _Field(
            label: 'Refuerzo / Próxima dosis',
            value: consulta.fechaVencimientoDesparasitacion != null
                ? formatDate(consulta.fechaVencimientoDesparasitacion!)
                : '-',
          ),
        ]);
      case TipoEvento.cirugia:
        fields.addAll([
          _Field(
            label: 'Protocolo anestésico',
            value: consulta.protocoloAnestesia ?? '-',
          ),
          const SizedBox(height: VeteSpacing.md),
          _Field(
            label: 'Observaciones',
            value: consulta.observaciones ?? '-',
          ),
        ]);
      case TipoEvento.consultaGeneral:
        break;
    }

    return VeteCard(
      padding: const EdgeInsets.all(VeteSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Detalles de ${consulta.tipoEvento.label}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: VeteSpacing.md),
          ...fields,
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
