import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/features/pedidos_proveedores/presentation/pages/pedidos_proveedores_page.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

class PedidoProveedorFormPage extends ConsumerStatefulWidget {
  final String? pedidoId;

  const PedidoProveedorFormPage({super.key, this.pedidoId});

  @override
  ConsumerState<PedidoProveedorFormPage> createState() =>
      _PedidoProveedorFormPageState();
}

class _PedidoProveedorFormPageState
    extends ConsumerState<PedidoProveedorFormPage> {
  static const _estados = ['Pendiente', 'En curso', 'Recibido'];

  late final TextEditingController _proveedor;
  late final TextEditingController _producto;
  late final TextEditingController _cantidad;
  String _estado = _estados.first;

  @override
  void initState() {
    super.initState();
    final pedido = ref.read(pedidosProveedoresProvider).where(
          (p) => p.id == widget.pedidoId,
        );
    final existente = pedido.isEmpty ? null : pedido.first;
    _proveedor = TextEditingController(text: existente?.proveedor ?? '');
    _producto = TextEditingController(text: existente?.producto ?? '');
    _cantidad =
        TextEditingController(text: existente?.cantidad.toString() ?? '1');
    _estado = existente?.estado ?? _estados.first;
  }

  @override
  void dispose() {
    _proveedor.dispose();
    _producto.dispose();
    _cantidad.dispose();
    super.dispose();
  }

  void _guardar() {
    final permiso = widget.pedidoId == null
        ? Permiso.pedidosProveedorCrear
        : Permiso.pedidosProveedorEditar;
    if (!ref.read(puedeProvider(permiso))) {
      _mensaje('No tenés permiso para guardar pedidos');
      return;
    }

    final proveedor = _proveedor.text.trim();
    final producto = _producto.text.trim();
    final cantidad = int.tryParse(_cantidad.text.trim()) ?? 0;
    if (proveedor.isEmpty || producto.isEmpty || cantidad <= 0) {
      _mensaje('Completá proveedor, producto y una cantidad mayor a cero');
      return;
    }

    final pedidos = ref.read(pedidosProveedoresProvider);
    final existenteIndex = pedidos.indexWhere((p) => p.id == widget.pedidoId);
    final nuevo = PedidoProveedor(
      id: widget.pedidoId ?? DateTime.now().microsecondsSinceEpoch.toString(),
      proveedor: proveedor,
      producto: producto,
      cantidad: cantidad,
      estado: _estado,
      fecha: DateTime.now(),
    );

    if (existenteIndex >= 0) {
      ref.read(pedidosProveedoresProvider.notifier).state = [
        for (var i = 0; i < pedidos.length; i++)
          i == existenteIndex ? nuevo : pedidos[i],
      ];
    } else {
      ref.read(pedidosProveedoresProvider.notifier).state = [
        ...pedidos,
        nuevo,
      ];
    }

    if (mounted) Navigator.of(context).pop(true);
  }

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: VeteAppBar(
        title: widget.pedidoId == null ? 'Nuevo pedido' : 'Editar pedido',
      ),
      body: ListView(
        padding: const EdgeInsets.all(VeteSpacing.lg),
        children: [
          TextField(
            key: const Key('field_pedido_proveedor'),
            controller: _proveedor,
            decoration: const InputDecoration(labelText: 'Proveedor'),
          ),
          const SizedBox(height: VeteSpacing.md),
          TextField(
            key: const Key('field_pedido_producto'),
            controller: _producto,
            decoration: const InputDecoration(labelText: 'Producto'),
          ),
          const SizedBox(height: VeteSpacing.md),
          TextField(
            key: const Key('field_pedido_cantidad'),
            controller: _cantidad,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Cantidad'),
          ),
          const SizedBox(height: VeteSpacing.md),
          DropdownButtonFormField<String>(
            key: const Key('field_pedido_estado'),
            initialValue: _estado,
            decoration: const InputDecoration(labelText: 'Estado'),
            items: [
              for (final estado in _estados)
                DropdownMenuItem(value: estado, child: Text(estado)),
            ],
            onChanged: (valor) {
              if (valor != null) setState(() => _estado = valor);
            },
          ),
          const SizedBox(height: VeteSpacing.xl),
          FilledButton.icon(
            key: const Key('btn_guardar_pedido'),
            onPressed: _guardar,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Guardar pedido'),
          ),
        ],
      ),
    );
  }
}
