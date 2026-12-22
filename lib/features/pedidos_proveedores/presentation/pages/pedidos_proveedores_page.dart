import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

class PedidoProveedor {
  final String id;
  final String proveedor;
  final String producto;
  final int cantidad;
  final String estado;
  final DateTime fecha;

  const PedidoProveedor({
    required this.id,
    required this.proveedor,
    required this.producto,
    required this.cantidad,
    required this.estado,
    required this.fecha,
  });

  PedidoProveedor copyWith({
    String? proveedor,
    String? producto,
    int? cantidad,
    String? estado,
  }) =>
      PedidoProveedor(
        id: id,
        proveedor: proveedor ?? this.proveedor,
        producto: producto ?? this.producto,
        cantidad: cantidad ?? this.cantidad,
        estado: estado ?? this.estado,
        fecha: fecha,
      );
}

final pedidosProveedoresProvider =
    StateProvider<List<PedidoProveedor>>((ref) => const []);

class PedidosProveedoresPage extends ConsumerWidget {
  const PedidosProveedoresPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pedidos = ref.watch(pedidosProveedoresProvider);
    final puedeCrear = ref.watch(puedeProvider(Permiso.pedidosProveedorCrear));
    final puedeEditar =
        ref.watch(puedeProvider(Permiso.pedidosProveedorEditar));
    final fecha = DateFormat('dd/MM/yyyy HH:mm');

    return Scaffold(
      appBar: const VeteAppBar(title: 'Pedidos a proveedores'),
      floatingActionButton: puedeCrear
          ? FloatingActionButton(
              key: const Key('btn_nuevo_pedido'),
              tooltip: 'Nuevo pedido',
              onPressed: () => context.push('/pedidos-proveedores/nuevo'),
              child: const Icon(Icons.add),
            )
          : null,
      body: pedidos.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(VeteSpacing.xl),
              children: [
                const SizedBox(height: VeteSpacing.xl),
                const Icon(Icons.local_shipping_outlined, size: 48),
                const SizedBox(height: VeteSpacing.md),
                Text(
                  'Todavía no hay pedidos a proveedores',
                  key: const Key('pedidos_vacio'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            )
          : ListView.separated(
              key: const Key('pedidos_lista'),
              padding: const EdgeInsets.all(VeteSpacing.lg),
              itemCount: pedidos.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: VeteSpacing.sm),
              itemBuilder: (context, index) {
                final pedido = pedidos[index];
                return VeteCard(
                  padding: const EdgeInsets.all(VeteSpacing.md),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(pedido.producto),
                    subtitle: Text(
                      '${pedido.proveedor} · ${pedido.cantidad} unidades · '
                      '${fecha.format(pedido.fecha)}',
                    ),
                    trailing: Text(pedido.estado),
                    onTap: puedeEditar
                        ? () => context
                            .push('/pedidos-proveedores/${pedido.id}/editar')
                        : null,
                  ),
                );
              },
            ),
    );
  }
}
