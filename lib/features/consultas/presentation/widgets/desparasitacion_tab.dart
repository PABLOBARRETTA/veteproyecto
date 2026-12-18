import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/core/utils/date_formatters.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/models/dosis_desparasitacion.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/construir_carnet_desparasitacion_usecase.dart';
import 'package:veteproyecto/features/consultas/presentation/widgets/estado_dosis_badge.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';

/// Carnet de desparasitaciones de una mascota.
///
/// Delega el cálculo en [ConstruirCarnetDesparasitacionUseCase], que agrupa por
/// producto y comparte la regla de vencimiento vigente con las alertas. Vive
/// embebida en el detalle de la mascota como pestaña, sin Scaffold propio.
class DesparasitacionTab extends ConsumerWidget {
  final String mascotaId;

  const DesparasitacionTab({
    super.key,
    required this.mascotaId,
  });

  static const ConstruirCarnetDesparasitacionUseCase _construirCarnet =
      ConstruirCarnetDesparasitacionUseCase();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consultasAsync = ref.watch(consultasByMascotaProvider(mascotaId));
    final diasAnticipacion = ref
            .watch(configuracionProvider)
            .valueOrNull
            ?.anticipacionSanitariasDias ??
        ConfiguracionRecordatorios.anticipacionSanitariasDiasDefault;

    return consultasAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) =>
          Center(child: Text('Error al cargar desparasitaciones: $error')),
      data: (consultas) {
        final carnet = _construirCarnet.call(
          consultas: consultas,
          now: DateTime.now(),
          diasAnticipacion: diasAnticipacion,
        );
        if (carnet.isEmpty) {
          return _EmptyState(mascotaId: mascotaId);
        }
        return _CarnetList(carnet: carnet);
      },
    );
  }
}

class _CarnetList extends StatelessWidget {
  final CarnetDesparasitacion carnet;

  const _CarnetList({required this.carnet});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('lista_desparasitacion'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(VeteSpacing.lg),
      children: [
        if (carnet.proximas.isNotEmpty)
          _DosisGroup(titulo: 'Próximas', dosis: carnet.proximas),
        if (carnet.vencidas.isNotEmpty)
          _DosisGroup(titulo: 'Vencidas', dosis: carnet.vencidas),
        if (carnet.aplicadas.isNotEmpty)
          _DosisGroup(titulo: 'Al día', dosis: carnet.aplicadas),
        if (carnet.sinFecha.isNotEmpty)
          _DosisGroup(titulo: 'Sin fecha', dosis: carnet.sinFecha),
      ],
    );
  }
}

class _DosisGroup extends StatelessWidget {
  final String titulo;
  final List<DosisDesparasitacion> dosis;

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
  final DosisDesparasitacion dosis;

  const _DosisCard({required this.dosis});

  @override
  Widget build(BuildContext context) {
    return VeteCard(
      key: Key('desparasitacion_${dosis.origen.id}'),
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
                ? 'Refuerzo: ${DateFormatters.formatDate(dosis.proximaDosis!)}'
                : 'Sin refuerzo programado',
            style: Theme.of(context).textTheme.bodySmall,
          ),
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
                    const Icon(Icons.pest_control_outlined, size: 64),
                    const SizedBox(height: VeteSpacing.lg),
                    Text(
                      'No hay desparasitaciones registradas',
                      key: const Key('desparasitacion_vacia'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: VeteSpacing.xs),
                    Text(
                      'Registrá la primera desparasitación para armar el '
                      'carnet de la mascota.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: VeteSpacing.lg),
                    FilledButton.icon(
                      key: const Key('btn_registrar_desparasitacion'),
                      onPressed: () =>
                          context.push('/consultas/nueva', extra: mascotaId),
                      icon: const Icon(Icons.add),
                      label: const Text('Registrar desparasitación'),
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
