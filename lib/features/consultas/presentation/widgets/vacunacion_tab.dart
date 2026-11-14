import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/core/utils/date_formatters.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/models/dosis_vacuna.dart';
import 'package:veteproyecto/features/consultas/presentation/widgets/estado_dosis_badge.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';

/// Carnet de vacunación de una mascota (REQ-040/045).
///
/// Observa las consultas y la ventana de anticipación configurada, y delega
/// el cálculo en [VacunacionNotifier]. Vive embebida en el detalle de la
/// mascota como tercera pestaña, sin Scaffold propio.
class VacunacionTab extends ConsumerWidget {
  final String mascotaId;

  const VacunacionTab({
    super.key,
    required this.mascotaId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consultasAsync = ref.watch(consultasByMascotaProvider(mascotaId));

    ref.listen<AsyncValue<ConfiguracionRecordatorios>>(
      configuracionProvider,
      (previous, next) {
        next.whenData(
          (config) => ref
              .read(vacunacionProvider(mascotaId).notifier)
              .updateDiasAnticipacion(config.anticipacionSanitariasDias),
        );
      },
    );

    ref.listen<AsyncValue<List<Consulta>>>(
      consultasByMascotaProvider(mascotaId),
      (previous, next) {
        next.whenData(
          (consultas) => ref
              .read(vacunacionProvider(mascotaId).notifier)
              .updateConsultas(consultas),
        );
      },
    );

    final carnet = ref.watch(vacunacionProvider(mascotaId));

    return consultasAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Text('Error al cargar vacunación: $error'),
      ),
      data: (_) {
        if (carnet.isEmpty) {
          return _EmptyState(mascotaId: mascotaId);
        }
        return _CarnetList(carnet: carnet);
      },
    );
  }
}

class _CarnetList extends StatelessWidget {
  final CarnetVacunacion carnet;

  const _CarnetList({required this.carnet});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('lista_vacunacion'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(VeteSpacing.lg),
      children: [
        if (carnet.aplicadas.isNotEmpty)
          _DosisGroup(titulo: 'Aplicadas', dosis: carnet.aplicadas),
        if (carnet.proximas.isNotEmpty)
          _DosisGroup(titulo: 'Próximas', dosis: carnet.proximas),
        if (carnet.vencidas.isNotEmpty)
          _DosisGroup(titulo: 'Vencidas', dosis: carnet.vencidas),
        if (carnet.sinFecha.isNotEmpty)
          _DosisGroup(titulo: 'Sin fecha', dosis: carnet.sinFecha),
      ],
    );
  }
}

class _DosisGroup extends StatelessWidget {
  final String titulo;
  final List<DosisVacuna> dosis;

  const _DosisGroup({required this.titulo, required this.dosis});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: VeteSpacing.sm),
          child: Text(
            titulo,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
        ...dosis.map((d) => _DosisCard(dosis: d)),
        const SizedBox(height: VeteSpacing.md),
      ],
    );
  }
}

class _DosisCard extends StatelessWidget {
  final DosisVacuna dosis;

  const _DosisCard({required this.dosis});

  @override
  Widget build(BuildContext context) {
    final lote = dosis.origen.loteVacuna?.trim();

    return VeteCard(
      key: Key('dosis_${dosis.origen.id}'),
      padding: const EdgeInsets.all(VeteSpacing.md),
      margin: const EdgeInsets.only(bottom: VeteSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dosis.nombre,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              const SizedBox(width: VeteSpacing.sm),
              EstadoDosisBadge(estado: dosis.estado),
            ],
          ),
          const SizedBox(height: VeteSpacing.xs),
          Text(
            'Aplicada: ${DateFormatters.formatDate(dosis.fechaAplicacion)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            dosis.proximaDosis != null
                ? 'Próxima dosis: '
                    '${DateFormatters.formatDate(dosis.proximaDosis!)}'
                : 'Sin próxima dosis',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (lote != null && lote.isNotEmpty) ...[
            const SizedBox(height: VeteSpacing.xs),
            Text(
              'Lote: $lote',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String mascotaId;

  const _EmptyState({required this.mascotaId});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(VeteSpacing.lg),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.vaccines_outlined, size: 64),
                    const SizedBox(height: VeteSpacing.lg),
                    Text(
                      'No hay vacunas registradas',
                      key: const Key('vacunacion_vacia'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: VeteSpacing.xs),
                    Text(
                      'Registrá la primera vacuna para armar el carnet '
                      'de la mascota.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: VeteSpacing.lg),
                    FilledButton.icon(
                      key: const Key('btn_registrar_vacuna'),
                      onPressed: () =>
                          context.push('/consultas/nueva', extra: mascotaId),
                      icon: const Icon(Icons.add),
                      label: const Text('Registrar vacuna'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
