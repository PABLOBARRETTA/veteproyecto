import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/core/utils/date_formatters.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_detail_page.dart';
import 'package:veteproyecto/features/mascotas/domain/models/visita_cliente.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

/// Card con el historial agregado de visitas de un cliente (REQ-050/051/052/053).
class HistorialVisitasCard extends ConsumerWidget {
  final String propietarioId;

  const HistorialVisitasCard({
    super.key,
    required this.propietarioId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    final historialAsync =
        ref.watch(historialVisitasClienteProvider(propietarioId));

    return VeteCard(
      key: const Key('historial-visitas-card'),
      child: Padding(
        padding: EdgeInsets.all(VeteSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Historial de visitas',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: VeteSpacing.md),
            historialAsync.when(
              loading: () => Center(
                key: const Key('historial-visitas-loading'),
                child: Padding(
                  padding: EdgeInsets.all(VeteSpacing.lg),
                  child: CircularProgressIndicator(
                    color: colors.accent,
                  ),
                ),
              ),
              error: (error, _) => _ErrorState(
                onRetry: () => ref.invalidate(
                  historialVisitasClienteProvider(propietarioId),
                ),
              ),
              data: (visitas) {
                if (visitas.isEmpty) {
                  return const _EmptyState();
                }
                return _VisitasList(visitas: visitas);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    return Center(
      key: const Key('historial-visitas-error'),
      child: Padding(
        padding: EdgeInsets.all(VeteSpacing.lg),
        child: Column(
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: colors.error,
            ),
            SizedBox(height: VeteSpacing.sm),
            Text(
              'Error al cargar el historial de visitas',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.error,
                fontSize: 14,
              ),
            ),
            SizedBox(height: VeteSpacing.md),
            ElevatedButton(
              key: const Key('historial-visitas-retry'),
              onPressed: onRetry,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    return Padding(
      key: const Key('historial-visitas-empty'),
      padding: EdgeInsets.all(VeteSpacing.xl),
      child: Column(
        children: [
          Icon(
            Icons.history,
            size: 64,
            color: colors.textSecondary,
          ),
          SizedBox(height: VeteSpacing.md),
          Text(
            'Sin visitas registradas',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitasList extends StatelessWidget {
  final List<VisitaCliente> visitas;

  const _VisitasList({required this.visitas});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: visitas.length,
      separatorBuilder: (context, index) => Divider(
        color: colors.divider,
        height: 1,
      ),
      itemBuilder: (context, index) => _VisitaTile(visita: visitas[index]),
    );
  }
}

class _VisitaTile extends StatelessWidget {
  final VisitaCliente visita;

  const _VisitaTile({required this.visita});

  String get _tipoLabel {
    switch (visita.tipo) {
      case TipoVisitaCliente.turno:
        return 'Turno';
      case TipoVisitaCliente.consulta:
        return 'Consulta';
    }
  }

  IconData get _tipoIcon {
    switch (visita.tipo) {
      case TipoVisitaCliente.turno:
        return Icons.event_note_outlined;
      case TipoVisitaCliente.consulta:
        return Icons.medical_services_outlined;
    }
  }

  ChipType get _chipType {
    final estado = visita.estado.toLowerCase();
    if (estado.contains('cancel') || estado.contains('ausente')) {
      return ChipType.error;
    }
    if (estado.contains('finaliz') ||
        estado.contains('atendid') ||
        estado.contains('confirmad')) {
      return ChipType.success;
    }
    if (estado.contains('pendiente')) {
      return ChipType.warning;
    }
    return ChipType.info;
  }

  void _abrirOrigen(BuildContext context) {
    switch (visita.tipo) {
      case TipoVisitaCliente.turno:
        context.push('/agenda/${visita.referenciaId}');
      case TipoVisitaCliente.consulta:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ConsultaDetailPage(consultaId: visita.referenciaId),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;
    return ListTile(
      key: Key('historial-visita-${visita.tipo.name}-${visita.id}'),
      onTap: () => _abrirOrigen(context),
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        _tipoIcon,
        color: colors.accent,
      ),
      title: Text(visita.titulo),
      subtitle: Text(
        '${DateFormatters.formatDate(visita.fecha)} · '
        '${visita.mascotaNombre} · $_tipoLabel',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          VeteChip(label: visita.estado, type: _chipType),
          IconButton(
            key: Key(
              'historial-visita-mascota-${visita.tipo.name}-${visita.id}',
            ),
            tooltip: 'Ver mascota',
            icon: const Icon(Icons.pets),
            onPressed: () => context.push('/mascotas/${visita.mascotaId}'),
          ),
        ],
      ),
    );
  }
}
