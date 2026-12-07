import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/inventario/application/providers/inventario_provider.dart';
import 'package:veteproyecto/features/inventario/domain/entities/medicamento.dart';
import 'package:veteproyecto/features/inventario/domain/entities/venta_item.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';

class _ItemCarrito {
  final Medicamento medicamento;
  final int cantidad;

  const _ItemCarrito({required this.medicamento, required this.cantidad});

  double get subtotal => medicamento.precio * cantidad;

  _ItemCarrito copyWith({int? cantidad}) => _ItemCarrito(
        medicamento: medicamento,
        cantidad: cantidad ?? this.cantidad,
      );
}

class NuevaVentaPage extends ConsumerStatefulWidget {
  const NuevaVentaPage({super.key});

  @override
  ConsumerState<NuevaVentaPage> createState() => _NuevaVentaPageState();
}

class _NuevaVentaPageState extends ConsumerState<NuevaVentaPage> {
  final _searchController = TextEditingController();
  final _observacionesController = TextEditingController();
  final List<_ItemCarrito> _carrito = [];
  TextEditingController? _propietarioController;
  Propietario? _propietarioSeleccionado;
  String _query = '';
  bool _guardando = false;

  static final NumberFormat _formato = NumberFormat.currency(
    locale: 'es_AR',
    symbol: r'$',
  );

  @override
  void dispose() {
    _searchController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  List<Medicamento> _sugerencias(List<Medicamento> medicamentos) {
    final texto = _query.trim().toLowerCase();
    if (texto.isEmpty) return const [];
    return medicamentos
        .where(
          (medicamento) =>
              medicamento.activo &&
              medicamento.stock > 0 &&
              !_carrito.any((item) => item.medicamento.id == medicamento.id) &&
              (medicamento.nombre.toLowerCase().contains(texto) ||
                  (medicamento.codigoBarras ?? '').toLowerCase().contains(
                        texto,
                      )),
        )
        .take(8)
        .toList();
  }

  String _describirPropietario(Propietario propietario) {
    final nombre = '${propietario.nombre} ${propietario.apellido}'.trim();
    final identificador = propietario.dni ?? propietario.id;
    return '$nombre · $identificador';
  }

  void _avisar(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  void _agregar(Medicamento medicamento) {
    if (medicamento.stock <= 0) {
      _avisar('${medicamento.nombre} no tiene stock disponible');
      return;
    }
    final indice = _carrito.indexWhere(
      (item) => item.medicamento.id == medicamento.id,
    );
    if (indice >= 0) {
      final actual = _carrito[indice];
      if (actual.cantidad >= medicamento.stock) {
        _avisar('No hay más stock disponible de ${medicamento.nombre}');
        return;
      }
      _carrito[indice] = actual.copyWith(cantidad: actual.cantidad + 1);
    } else {
      _carrito.add(_ItemCarrito(medicamento: medicamento, cantidad: 1));
    }
    setState(() {
      _query = '';
      _searchController.clear();
    });
  }

  void _cambiarCantidad(_ItemCarrito item, int delta) {
    final nuevaCantidad = item.cantidad + delta;
    if (nuevaCantidad > item.medicamento.stock) {
      _avisar('No hay más stock disponible de ${item.medicamento.nombre}');
      return;
    }
    if (nuevaCantidad <= 0) {
      setState(
        () => _carrito.removeWhere(
          (actual) => actual.medicamento.id == item.medicamento.id,
        ),
      );
      return;
    }
    setState(
      () => _carrito[_carrito.indexWhere(
        (actual) => actual.medicamento.id == item.medicamento.id,
      )] = item.copyWith(cantidad: nuevaCantidad),
    );
  }

  double get _total => _carrito.fold(0, (suma, item) => suma + item.subtotal);

  Future<void> _confirmar() async {
    final usuario = ref.read(usuarioActualProvider);
    if (usuario == null) {
      _avisar('Debe iniciar sesión para registrar la venta');
      return;
    }
    if (_carrito.isEmpty) {
      _avisar('Agregue al menos un medicamento al carrito');
      return;
    }

    setState(() => _guardando = true);
    try {
      final propietario = _propietarioSeleccionado?.id ??
          _propietarioController?.text.trim() ??
          '';
      final observaciones = _observacionesController.text.trim();
      final id = await ref.read(crearVentaUseCaseProvider).call(
            usuarioId: usuario.id,
            items: [
              for (final item in _carrito)
                VentaItem(
                  medicamentoId: item.medicamento.id,
                  cantidad: item.cantidad,
                ),
            ],
            propietarioId: propietario.isEmpty ? null : propietario,
            observaciones: observaciones.isEmpty ? null : observaciones,
          );
      if (!mounted) return;
      setState(() {
        _carrito.clear();
        _propietarioSeleccionado = null;
        _propietarioController?.clear();
        _observacionesController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Venta $id registrada'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorFormatter.toUserMessage(error)),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final medicamentosAsync = ref.watch(medicamentosActivosProvider);
    final propietariosAsync = ref.watch(propietariosListProvider);

    return Scaffold(
      appBar: const VeteAppBar(title: 'Nueva venta'),
      body: medicamentosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text(ErrorFormatter.toUserMessage(error))),
        data: (medicamentos) {
          final sugerencias = _sugerencias(medicamentos);

          // SingleChildScrollView evita el "bottom overflowed": cuando se
          // despliega la lista de sugerencias (180px extra), el contenido
          // puede superar el alto disponible y antes no había forma de
          // desplazarse para verlo completo.
          return SingleChildScrollView(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: TextField(
                    key: const Key('venta-buscar-field'),
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Buscar por nombre o código de barras...',
                      prefixIcon: Icon(Icons.qr_code_scanner_outlined),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) => setState(() => _query = value.trim()),
                  ),
                ),
                if (_query.isNotEmpty)
                  SizedBox(
                    height: 180,
                    child: sugerencias.isEmpty
                        ? const Center(child: Text('Sin coincidencias'))
                        : ListView.builder(
                            key: const Key('venta-sugerencias'),
                            itemCount: sugerencias.length,
                            itemBuilder: (context, index) {
                              final medicamento = sugerencias[index];
                              return ListTile(
                                key: Key('sugerencia-${medicamento.id}'),
                                title: Text(medicamento.nombre),
                                subtitle: Text(
                                  [
                                    medicamento.codigoBarras ?? '',
                                    'Stock: ${medicamento.stock}',
                                    _formato.format(medicamento.precio),
                                  ].where((s) => s.isNotEmpty).join(' · '),
                                ),
                                trailing: const Icon(Icons.add),
                                onTap: () => _agregar(medicamento),
                              );
                            },
                          ),
                  ),
                _carrito.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: Text('El carrito está vacío')),
                      )
                    : ListView.builder(
                        key: const Key('venta-carrito'),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _carrito.length,
                        itemBuilder: (context, index) {
                          final item = _carrito[index];
                          return ListTile(
                            key: Key('carrito-${item.medicamento.id}'),
                            title: Text(item.medicamento.nombre),
                            subtitle: Text(
                              '${_formato.format(item.medicamento.precio)} c/u · ${_formato.format(item.subtotal)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  key: Key(
                                    'cantidad-menos-${item.medicamento.id}',
                                  ),
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () => _cambiarCantidad(item, -1),
                                ),
                                Text(
                                  '${item.cantidad}',
                                  key: Key(
                                    'cantidad-${item.medicamento.id}',
                                  ),
                                ),
                                IconButton(
                                  key: Key(
                                    'cantidad-mas-${item.medicamento.id}',
                                  ),
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: () => _cambiarCantidad(item, 1),
                                ),
                                IconButton(
                                  key: Key(
                                    'eliminar-${item.medicamento.id}',
                                  ),
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => _cambiarCantidad(
                                    item,
                                    -item.cantidad,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Autocomplete<Propietario>(
                        displayStringForOption: _describirPropietario,
                        optionsBuilder: (textEditingValue) {
                          final texto =
                              textEditingValue.text.trim().toLowerCase();
                          if (texto.isEmpty) return const <Propietario>[];
                          return (propietariosAsync.value ??
                                  const <Propietario>[])
                              .where(
                                (propietario) =>
                                    propietario.estado &&
                                    (_describirPropietario(propietario)
                                            .toLowerCase()
                                            .contains(texto) ||
                                        propietario.id
                                            .toLowerCase()
                                            .contains(texto)),
                              )
                              .take(8);
                        },
                        onSelected: (propietario) {
                          setState(
                              () => _propietarioSeleccionado = propietario);
                        },
                        fieldViewBuilder: (
                          fieldContext,
                          controller,
                          focusNode,
                          onFieldSubmitted,
                        ) {
                          _propietarioController = controller;
                          return TextField(
                            key: const Key('venta-propietario-id'),
                            controller: controller,
                            focusNode: focusNode,
                            onSubmitted: (_) => onFieldSubmitted(),
                            onChanged: (_) {
                              if (_propietarioSeleccionado != null) {
                                setState(
                                  () => _propietarioSeleccionado = null,
                                );
                              }
                            },
                            decoration: const InputDecoration(
                              labelText: 'Propietario (opcional)',
                              border: OutlineInputBorder(),
                              hintText: 'Buscar por nombre, DNI o ID...',
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        key: const Key('venta-observaciones'),
                        controller: _observacionesController,
                        decoration: const InputDecoration(
                          labelText: 'Observaciones (opcional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total'),
                          Text(
                            _formato.format(_total),
                            key: const Key('venta-total'),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        key: const Key('venta-confirmar'),
                        onPressed: _guardando ? null : _confirmar,
                        child: _guardando
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Registrar venta'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
