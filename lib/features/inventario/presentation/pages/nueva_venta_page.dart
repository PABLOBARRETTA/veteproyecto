import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/facturacion/application/providers/facturacion_provider.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/comprobante_fiscal.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';
import 'package:veteproyecto/features/inventario/application/providers/inventario_provider.dart';
import 'package:veteproyecto/features/inventario/domain/entities/factura_arca.dart';
import 'package:veteproyecto/features/inventario/domain/entities/medicamento.dart';
import 'package:veteproyecto/features/inventario/domain/entities/venta_item.dart';
import 'package:veteproyecto/features/inventario/domain/services/arca_draft_builder.dart';
import 'package:veteproyecto/features/inventario/presentation/widgets/comprobante_arca_dialog.dart';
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
  final _docReceptorController = TextEditingController();
  final List<_ItemCarrito> _carrito = [];
  TextEditingController? _propietarioController;
  Propietario? _propietarioSeleccionado;
  String _query = '';
  bool _guardando = false;
  bool _emitirArca = false;
  MedioPago _medioPago = MedioPago.efectivo;
  CondicionIvaReceptor _condicionIvaReceptor =
      CondicionIvaReceptor.consumidorFinal;
  TipoComprobanteArca? _tipoComprobanteForzado;

  static final NumberFormat _formato = NumberFormat.currency(
    locale: 'es_AR',
    symbol: r'$',
  );

  @override
  void dispose() {
    _searchController.dispose();
    _observacionesController.dispose();
    _docReceptorController.dispose();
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
    return '$nombre - $identificador';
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

    final arcaService = ref.read(arcaComprobanteServiceProvider);
    final arcaConfig = ref.read(arcaConfigProvider);
    if (_emitirArca && !arcaConfig.configurada) {
      _avisar(
        'ARCA no está configurado. Definí ARCA_CUIT_EMISOR, ARCA_PUNTO_VENTA y ARCA_BACKEND_URL.',
      );
      return;
    }

    setState(() => _guardando = true);
    String? ventaId;
    try {
      final propietario = _propietarioSeleccionado?.id ??
          _propietarioController?.text.trim() ??
          '';
      final observaciones = _observacionesController.text.trim();
      ventaId = await ref.read(crearVentaUseCaseProvider).call(
            usuarioId: usuario.id,
            items: [
              for (final item in _carrito)
                VentaItem(
                  medicamentoId: item.medicamento.id,
                  cantidad: item.cantidad,
                ),
            ],
            propietarioId: propietario.isEmpty ? null : propietario,
            medioPago: _medioPago,
            observaciones: observaciones.isEmpty ? null : observaciones,
          );

      CaeResultado? cae;
      ComprobanteFiscalDraft? draft;
      Object? errorArca;
      if (_emitirArca) {
        try {
          final builder = ref.read(arcaDraftBuilderProvider);
          final receptor = _propietarioSeleccionado;
          final receptorConDoc = _conDocReceptor(receptor);
          draft = builder.build(
            lineas: [
              for (final item in _carrito)
                ArcaLineaVenta(
                  descripcion: item.medicamento.nombre,
                  cantidad: item.cantidad,
                  precioUnitarioFinal: item.medicamento.precio,
                  alicuotaIva: item.medicamento.alicuotaIva,
                ),
            ],
            propietario: receptorConDoc,
            condicionIvaReceptor: _condicionIvaReceptor,
            tipoForzado: _tipoComprobanteForzado,
            observaciones: observaciones.isEmpty
                ? 'Venta $ventaId'
                : 'Venta $ventaId - $observaciones',
          );
          cae = await arcaService.solicitarCae(draft);
          try {
            await ref.read(comprobantesRepositoryProvider).registrar(
                  ComprobanteFiscal.desdeEmision(
                    ventaId: ventaId,
                    draft: draft,
                    resultado: cae,
                    config: arcaConfig,
                    observaciones: observaciones.isEmpty
                        ? null
                        : observaciones,
                  ),
                );
          } catch (_) {
            // Persistir el comprobante no debe romper la venta ni el CAE.
          }
        } catch (e) {
          errorArca = e;
        }
      }

      if (!mounted) return;
      final lineasDialog = [
        for (final item in _carrito)
          (
            nombre: item.medicamento.nombre,
            cantidad: item.cantidad,
            precio: item.medicamento.precio,
            alicuota: item.medicamento.alicuotaIva,
          ),
      ];
      setState(() {
        _carrito.clear();
        _propietarioSeleccionado = null;
        _propietarioController?.clear();
        _observacionesController.clear();
        _docReceptorController.clear();
        _emitirArca = false;
        _medioPago = MedioPago.efectivo;
      });

      if (errorArca != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Venta $ventaId registrada, pero falló la emisión ARCA: ${ErrorFormatter.toUserMessage(errorArca)}',
            ),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cae != null
              ? 'Venta $ventaId registrada y factura ARCA emitida (CAE ${cae.cae})'
              : 'Venta $ventaId registrada'),
          backgroundColor: Colors.green,
        ),
      );

      if (cae != null && draft != null && mounted) {
        await showDialog<void>(
          context: context,
          builder: (_) => ComprobanteArcaDialog(
            draft: draft!,
            resultado: cae!,
            config: arcaConfig,
            lineas: lineasDialog,
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      final prefijo = ventaId == null ? '' : 'Venta $ventaId registrada. ';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$prefijo${ErrorFormatter.toUserMessage(error)}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Propietario? _conDocReceptor(Propietario? p) {
    final doc = _docReceptorController.text.trim();
    if (doc.isEmpty) return p;
    if (p == null) {
      return Propietario(
        id: 'tmp-receptor',
        nombre: 'Consumidor',
        apellido: 'Final',
        dni: doc,
        telefono: '',
        fechaAlta: DateTime(2000),
      );
    }
    if ((p.dni ?? '').trim().isEmpty) {
      return p.copyWith(dni: doc);
    }
    return p;
  }

  @override
  Widget build(BuildContext context) {
    final medicamentosAsync = ref.watch(medicamentosActivosProvider);
    final propietariosAsync = ref.watch(propietariosListProvider);
    final arcaConfig = ref.watch(arcaConfigProvider);

    return Scaffold(
      appBar: const VeteAppBar(title: 'Nueva venta'),
      body: medicamentosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text(ErrorFormatter.toUserMessage(error))),
        data: (medicamentos) {
          final sugerencias = _sugerencias(medicamentos);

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
                      DropdownButtonFormField<MedioPago>(
                        key: const Key('venta-medio-pago'),
                        initialValue: _medioPago,
                        decoration: const InputDecoration(
                          labelText: 'Medio de pago',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final medio in MedioPago.values)
                            DropdownMenuItem(
                              value: medio,
                              child: Text(medio.label),
                            ),
                        ],
                        onChanged: (v) => setState(
                          () => _medioPago = v ?? MedioPago.efectivo,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        key: const Key('venta-emitir-arca'),
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Emitir factura ARCA'),
                        subtitle: Text(
                          arcaConfig.configurada
                              ? 'PV ${arcaConfig.puntoVenta.toString().padLeft(4, '0')} · CUIT ${arcaConfig.cuitEmisor} · ${arcaConfig.esHomologacion ? 'HOMOLOGACIÓN' : 'PRODUCCIÓN'}'
                              : 'No configurado (ARCA_CUIT_EMISOR / ARCA_PUNTO_VENTA / ARCA_BACKEND_URL)',
                        ),
                        value: _emitirArca,
                        onChanged: (v) => setState(() => _emitirArca = v),
                      ),
                      if (_emitirArca) ...[
                        DropdownButtonFormField<CondicionIvaReceptor>(
                          key: const Key('venta-arca-condicion-iva'),
                          initialValue: _condicionIvaReceptor,
                          decoration: const InputDecoration(
                            labelText: 'Condición IVA receptor',
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            for (final c in CondicionIvaReceptor.values)
                              DropdownMenuItem(value: c, child: Text(c.label)),
                          ],
                          onChanged: (v) => setState(() =>
                              _condicionIvaReceptor =
                                  v ?? CondicionIvaReceptor.consumidorFinal),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<TipoComprobanteArca?>(
                          key: const Key('venta-arca-tipo-comprobante'),
                          initialValue: _tipoComprobanteForzado,
                          decoration: const InputDecoration(
                            labelText: 'Tipo comprobante (auto si vacío)',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem<TipoComprobanteArca?>(
                                value: null,
                                child:
                                    Text('Automático (según emisor/receptor)')),
                            DropdownMenuItem(
                                value: TipoComprobanteArca.facturaA,
                                child: Text('Factura A')),
                            DropdownMenuItem(
                                value: TipoComprobanteArca.facturaB,
                                child: Text('Factura B')),
                            DropdownMenuItem(
                                value: TipoComprobanteArca.facturaC,
                                child: Text('Factura C')),
                          ],
                          onChanged: (v) =>
                              setState(() => _tipoComprobanteForzado = v),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          key: const Key('venta-arca-doc-receptor'),
                          controller: _docReceptorController,
                          decoration: const InputDecoration(
                            labelText: 'CUIT/DNI receptor (opcional, override)',
                            border: OutlineInputBorder(),
                            hintText:
                                'Solo dígitos. Vacío = toma DNI del propietario / CF',
                          ),
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 8),
                      ],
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
                            : Text(_emitirArca
                                ? 'Registrar venta y emitir ARCA'
                                : 'Registrar venta'),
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
