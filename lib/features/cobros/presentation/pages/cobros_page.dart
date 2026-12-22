import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/features/cobros/application/providers/cobros_provider.dart';
import 'package:veteproyecto/features/cobros/domain/entities/orden_de_cobro.dart';

class CobrosPage extends ConsumerWidget {
  const CobrosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cobrosAsync = ref.watch(ordenesCobroRecientesProvider);
    final moneda = NumberFormat.currency(locale: 'es_AR', symbol: r'$');
    final fecha = DateFormat('dd/MM/yyyy HH:mm');

    return Scaffold(
      appBar: const VeteAppBar(title: 'Cobros'),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(ordenesCobroRecientesProvider);
          await ref.read(ordenesCobroRecientesProvider.future);
        },
        child: cobrosAsync.when(
          loading: () => const Center(
            key: Key('cobros_loading'),
            child: CircularProgressIndicator(),
          ),
          error: (error, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(VeteSpacing.lg),
            children: [
              Text(
                'No se pudieron cargar los cobros: '
                '${ErrorFormatter.toUserMessage(error)}',
                key: const Key('cobros_error'),
              ),
            ],
          ),
          data: (cobros) {
            if (cobros.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(VeteSpacing.xl),
                children: [
                  const SizedBox(height: VeteSpacing.xl),
                  const Icon(Icons.receipt_long_outlined, size: 48),
                  const SizedBox(height: VeteSpacing.md),
                  Text(
                    'Todavía no hay cobros registrados',
                    key: const Key('cobros_vacio'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              );
            }

            return ListView.separated(
              key: const Key('cobros_lista'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(VeteSpacing.lg),
              itemCount: cobros.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: VeteSpacing.sm),
              itemBuilder: (context, index) => _CobroCard(
                  cobro: cobros[index], moneda: moneda, fecha: fecha),
            );
          },
        ),
      ),
    );
  }
}

class _CobroCard extends StatelessWidget {
  final OrdenDeCobro cobro;
  final NumberFormat moneda;
  final DateFormat fecha;

  const _CobroCard({
    required this.cobro,
    required this.moneda,
    required this.fecha,
  });

  @override
  Widget build(BuildContext context) {
    return VeteCard(
      padding: const EdgeInsets.all(VeteSpacing.md),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          cobro.items.isEmpty ? 'Cobro' : cobro.items.first.descripcion,
        ),
        subtitle: Text(
          '${fecha.format(cobro.fechaPago ?? cobro.fechaCreacion)} · '
          '${cobro.estado.label}',
        ),
        trailing: Text(
          moneda.format(cobro.total),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}
