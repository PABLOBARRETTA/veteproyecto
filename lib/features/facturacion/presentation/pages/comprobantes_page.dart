import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/features/cobros/application/providers/cobros_provider.dart';
import 'package:veteproyecto/features/cobros/domain/entities/estado_orden_cobro.dart';
import 'package:veteproyecto/features/cobros/domain/entities/orden_de_cobro.dart';
import 'package:veteproyecto/features/facturacion/application/providers/facturacion_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

/// Vista de comprobantes: lista los recibos de cobro más recientes y permite
/// descargar/imprimir cada uno como PDF.
class ComprobantesPage extends ConsumerWidget {
  const ComprobantesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recibosAsync = ref.watch(ordenesCobroRecientesProvider);

    return Scaffold(
      appBar: const VeteAppBar(title: 'Comprobantes'),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(ordenesCobroRecientesProvider);
          await ref.read(ordenesCobroRecientesProvider.future);
        },
        child: recibosAsync.when(
          loading: () => const Center(
            key: Key('comprobantes_loading'),
            child: CircularProgressIndicator(),
          ),
          error: (error, _) => _EstadoError(
            error: error,
            onReintentar: () => ref.invalidate(ordenesCobroRecientesProvider),
          ),
          data: (recibos) {
            if (recibos.isEmpty) return const _EstadoVacio();
            return ListView.separated(
              key: const Key('comprobantes_lista'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(VeteSpacing.md),
              itemCount: recibos.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: VeteSpacing.sm),
              itemBuilder: (context, index) => _ReciboCard(
                orden: recibos[index],
                indice: index,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ReciboCard extends ConsumerStatefulWidget {
  final OrdenDeCobro orden;
  final int indice;

  const _ReciboCard({required this.orden, required this.indice});

  @override
  ConsumerState<_ReciboCard> createState() => _ReciboCardState();
}

class _ReciboCardState extends ConsumerState<_ReciboCard> {
  static final _moneda = NumberFormat.currency(locale: 'es_AR', symbol: r'$');
  static final _fecha = DateFormat('dd/MM/yyyy HH:mm');

  bool _imprimiendo = false;

  Future<void> _imprimir() async {
    if (_imprimiendo) return;
    setState(() => _imprimiendo = true);
    try {
      final orden = widget.orden;
      final mascotaId = orden.mascotaId;
      final mascota = mascotaId == null
          ? null
          : await ref.read(mascotaByIdProvider(mascotaId).future);
      final propietario =
          await ref.read(getPropietarioByIdProvider(orden.propietarioId).future);
      final cliente = propietario == null
          ? null
          : '${propietario.nombre} ${propietario.apellido}'.trim();

      final service = ref.read(comprobantePdfServiceProvider);
      final bytes = await service.buildPdf(
        orden: orden,
        clienteNombre: cliente,
        mascotaNombre: mascota?.nombre,
      );
      await service.shareOrPrint(bytes, fileName: service.fileNameFor(orden));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            key: const Key('comprobante_error_imprimir'),
            content: Text(
              'No se pudo generar el recibo: '
              '${ErrorFormatter.toUserMessage(error)}',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _imprimiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;
    final orden = widget.orden;
    final fecha = orden.fechaPago ?? orden.fechaCreacion;

    return VeteCard(
      padding: const EdgeInsets.all(VeteSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recibo de cobro',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _fecha.format(fecha),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: VeteSpacing.sm),
              Text(
                _moneda.format(orden.total),
                style: theme.textTheme.titleLarge,
              ),
            ],
          ),
          const SizedBox(height: VeteSpacing.sm),
          Wrap(
            spacing: VeteSpacing.sm,
            runSpacing: VeteSpacing.xs,
            children: [
              _Etiqueta(
                texto: orden.estado.label,
                color: _colorEstado(orden.estado, colors),
              ),
              _Etiqueta(
                texto: orden.medioPago?.label ?? 'Sin medio de pago',
                color: colors.primary,
              ),
            ],
          ),
          const SizedBox(height: VeteSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: Key('btn_imprimir_recibo_${widget.indice}'),
              onPressed: _imprimiendo ? null : _imprimir,
              icon: _imprimiendo
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('Descargar / Imprimir Recibo'),
            ),
          ),
        ],
      ),
    );
  }

  Color _colorEstado(EstadoOrdenCobro estado, VeteColors colors) {
    switch (estado) {
      case EstadoOrdenCobro.pagada:
        return colors.success;
      case EstadoOrdenCobro.pendiente:
        return colors.warning;
      case EstadoOrdenCobro.anulada:
        return colors.error;
    }
  }
}

class _Etiqueta extends StatelessWidget {
  final String texto;
  final Color color;

  const _Etiqueta({required this.texto, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(VeteRadii.sm),
        border: Border.all(color: color),
      ),
      child: Text(
        texto,
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _EstadoVacio extends StatelessWidget {
  const _EstadoVacio();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(VeteSpacing.xl),
      children: [
        const SizedBox(height: VeteSpacing.xl),
        Icon(Icons.receipt_long_outlined, size: 48, color: colors.textSecondary),
        const SizedBox(height: VeteSpacing.md),
        Text(
          'Todavía no hay comprobantes registrados',
          key: const Key('comprobantes_vacio'),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
      ],
    );
  }
}

class _EstadoError extends StatelessWidget {
  final Object error;
  final VoidCallback onReintentar;

  const _EstadoError({required this.error, required this.onReintentar});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(VeteSpacing.xl),
      children: [
        const SizedBox(height: VeteSpacing.xl),
        Icon(Icons.error_outline, size: 48, color: colors.error),
        const SizedBox(height: VeteSpacing.md),
        Text(
          'No se pudieron cargar los comprobantes',
          key: const Key('comprobantes_error'),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: VeteSpacing.xs),
        Text(
          '$error',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall
              ?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: VeteSpacing.lg),
        Center(
          child: FilledButton.icon(
            key: const Key('btn_reintentar_comprobantes'),
            onPressed: onReintentar,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ),
      ],
    );
  }
}
