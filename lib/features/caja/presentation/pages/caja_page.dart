import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/features/caja/application/providers/caja_provider.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

class CajaPage extends ConsumerWidget {
  const CajaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesionAsync = ref.watch(sesionCajaActivaProvider);
    final arqueoAsync = ref.watch(arqueoSesionActivaProvider);
    final puedeGestionar = ref.watch(puedeProvider(Permiso.cajaGestionar));
    final moneda = NumberFormat.currency(locale: 'es_AR', symbol: r'$');

    return Scaffold(
      appBar: VeteAppBar(
        title: 'Caja',
        actions: [
          if (puedeGestionar)
            IconButton(
              key: const Key('btn_actualizar_caja'),
              tooltip: 'Actualizar',
              icon: const Icon(Icons.refresh),
              onPressed: () {
                ref.invalidate(sesionCajaActivaProvider);
                ref.invalidate(arqueoSesionActivaProvider);
                ref.invalidate(historialSesionesCajaProvider);
              },
            ),
        ],
      ),
      floatingActionButton: sesionAsync.when(
        data: (sesion) => sesion == null
            ? (puedeGestionar
                ? FloatingActionButton(
                    key: const Key('btn_abrir_caja'),
                    tooltip: 'Abrir caja',
                    onPressed: () => _abrirCaja(context, ref),
                    child: const Icon(Icons.lock_open),
                  )
                : null)
            : (puedeGestionar
                ? FloatingActionButton(
                    key: const Key('btn_cerrar_caja'),
                    tooltip: 'Cerrar caja',
                    onPressed: () => _cerrarCaja(context, ref, sesion.id),
                    child: const Icon(Icons.lock),
                  )
                : null),
        loading: () => null,
        error: (_, __) => null,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(sesionCajaActivaProvider);
          ref.invalidate(arqueoSesionActivaProvider);
          await ref.read(sesionCajaActivaProvider.future);
        },
        child: sesionAsync.when(
          loading: () => const Center(
            key: Key('caja_loading'),
            child: CircularProgressIndicator(),
          ),
          error: (error, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(VeteSpacing.lg),
            children: [
              Text(
                'No se pudo cargar la caja: ${ErrorFormatter.toUserMessage(error)}',
                key: const Key('caja_error'),
              ),
            ],
          ),
          data: (sesion) {
            if (sesion == null) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(VeteSpacing.xl),
                children: [
                  const SizedBox(height: VeteSpacing.xl),
                  const Icon(Icons.account_balance_wallet_outlined, size: 48),
                  const SizedBox(height: VeteSpacing.md),
                  Text(
                    'No hay una sesión de caja abierta',
                    key: const Key('caja_sin_sesion'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              );
            }

            final arqueo = arqueoAsync.valueOrNull;
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(VeteSpacing.lg),
              children: [
                VeteCard(
                  key: const Key('caja_sesion_activa'),
                  padding: const EdgeInsets.all(VeteSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sesión abierta',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: VeteSpacing.sm),
                      Text(
                        'Apertura: ${DateFormat('dd/MM/yyyy HH:mm').format(sesion.fechaApertura)}',
                      ),
                      Text(
                          'Saldo inicial: ${moneda.format(sesion.saldoInicial)}'),
                      if (arqueo != null) ...[
                        const SizedBox(height: VeteSpacing.sm),
                        Text(
                          'Saldo esperado: ${moneda.format(arqueo.saldoEsperado)}',
                          key: const Key('caja_saldo_esperado'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                            'Ingresos: ${moneda.format(arqueo.totalIngresos)}'),
                        Text('Egresos: ${moneda.format(arqueo.totalEgresos)}'),
                      ],
                    ],
                  ),
                ),
                if (sesion.id != null) ...[
                  const SizedBox(height: VeteSpacing.lg),
                  Text(
                    'Movimientos',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: VeteSpacing.sm),
                  _MovimientosSesion(sesionId: sesion.id!, moneda: moneda),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _abrirCaja(BuildContext context, WidgetRef ref) async {
    final usuario = ref.read(usuarioActualProvider);
    if (usuario == null) return;
    final saldoController = TextEditingController(text: '0');
    final observacionesController = TextEditingController();
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Abrir caja'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('field_saldo_inicial'),
              controller: saldoController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Saldo inicial'),
            ),
            const SizedBox(height: VeteSpacing.sm),
            TextField(
              controller: observacionesController,
              decoration: const InputDecoration(labelText: 'Observaciones'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('btn_confirmar_abrir_caja'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Abrir'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;

    try {
      await ref.read(abrirSesionCajaUseCaseProvider).call(
            usuarioId: usuario.id,
            saldoInicial: _parseDouble(saldoController.text),
            observaciones: observacionesController.text,
          );
      ref.invalidate(sesionCajaActivaProvider);
      ref.invalidate(arqueoSesionActivaProvider);
      ref.invalidate(historialSesionesCajaProvider);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorFormatter.toUserMessage(error))),
      );
    }
  }

  Future<void> _cerrarCaja(
    BuildContext context,
    WidgetRef ref,
    String? sesionId,
  ) async {
    if (sesionId == null) return;
    final usuario = ref.read(usuarioActualProvider);
    final saldoController = TextEditingController();
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cerrar caja'),
        content: TextField(
          key: const Key('field_saldo_contado'),
          controller: saldoController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Saldo contado'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('btn_confirmar_cerrar_caja'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;

    try {
      await ref.read(cerrarSesionCajaUseCaseProvider).call(
            sesionId: sesionId,
            saldoContado: _parseDouble(saldoController.text),
            usuarioCierreId: usuario?.id,
          );
      ref.invalidate(sesionCajaActivaProvider);
      ref.invalidate(arqueoSesionActivaProvider);
      ref.invalidate(historialSesionesCajaProvider);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorFormatter.toUserMessage(error))),
      );
    }
  }

  double _parseDouble(String texto) =>
      double.tryParse(texto.trim().replaceAll(',', '.')) ?? 0;
}

class _MovimientosSesion extends ConsumerWidget {
  final String sesionId;
  final NumberFormat moneda;

  const _MovimientosSesion({required this.sesionId, required this.moneda});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movimientosAsync = ref.watch(movimientosSesionProvider(sesionId));
    return movimientosAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) =>
          Text('No se pudieron cargar los movimientos: $error'),
      data: (movimientos) {
        if (movimientos.isEmpty) {
          return const Text('Todavía no hay movimientos en esta sesión.');
        }
        return Column(
          key: const Key('caja_movimientos'),
          children: [
            for (final movimiento in movimientos)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(movimiento.concepto ?? movimiento.tipo.label),
                subtitle: Text(DateFormat('HH:mm').format(movimiento.fecha)),
                trailing: Text(
                  '${movimiento.esIngreso ? '+' : '-'}${moneda.format(movimiento.monto)}',
                ),
              ),
          ],
        );
      },
    );
  }
}
