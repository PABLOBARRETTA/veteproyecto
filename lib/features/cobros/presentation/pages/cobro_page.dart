import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/features/caja/application/providers/caja_provider.dart';
import 'package:veteproyecto/features/cobros/application/providers/cobros_provider.dart';
import 'package:veteproyecto/features/cobros/domain/entities/orden_cobro_item.dart';
import 'package:veteproyecto/features/cobros/domain/entities/orden_de_cobro.dart';
import 'package:veteproyecto/features/cobros/domain/entities/tipo_concepto_cobro.dart';
import 'package:veteproyecto/features/cobros/domain/exceptions/cobro_exceptions.dart';
import 'package:veteproyecto/features/facturacion/application/providers/facturacion_provider.dart';
import 'package:veteproyecto/features/facturacion/domain/entities/medio_pago.dart';
import 'package:veteproyecto/features/inventario/application/providers/inventario_provider.dart';
import 'package:veteproyecto/features/inventario/domain/services/arca_draft_builder.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';

/// Registra el pago de una orden de cobro y genera el ingreso de caja.
class CobroPage extends ConsumerStatefulWidget {
  final String mascotaId;
  final String? turnoId;
  final String? consultaId;
  final String? propietarioId;
  final String titulo;
  final List<OrdenCobroItem> conceptosIniciales;

  const CobroPage({
    super.key,
    required this.mascotaId,
    this.turnoId,
    this.consultaId,
    this.propietarioId,
    this.titulo = 'Registrar cobro',
    this.conceptosIniciales = const [],
  });

  @override
  ConsumerState<CobroPage> createState() => _CobroPageState();
}

class _CobroPageState extends ConsumerState<CobroPage> {
  final _observacionesController = TextEditingController();
  late final List<_ConceptoForm> _conceptos;
  MedioPago _medioPago = MedioPago.efectivo;
  bool _emitirArca = false;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _conceptos = widget.conceptosIniciales
        .map(_ConceptoForm.fromItem)
        .toList(growable: true);
    if (_conceptos.isEmpty) {
      _conceptos.add(_ConceptoForm.honorarios());
    }
  }

  @override
  void dispose() {
    _observacionesController.dispose();
    for (final concepto in _conceptos) {
      concepto.dispose();
    }
    super.dispose();
  }

  double get _total => _conceptos.fold<double>(
      0, (total, concepto) => total + concepto.subtotal);

  void _agregarConcepto() {
    setState(() =>
        _conceptos.add(_ConceptoForm(tipo: TipoConceptoCobro.medicamentos)));
  }

  void _quitarConcepto(int index) {
    setState(() {
      final concepto = _conceptos.removeAt(index);
      concepto.dispose();
    });
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  /// Diálogo de cierre del cobro con la acción de descargar/imprimir recibo.
  Future<void> _mostrarReciboRegistrado(OrdenDeCobro orden) async {
    final imprimir = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cobro registrado'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total: \$ ${orden.total.toStringAsFixed(2)}'),
            const SizedBox(height: 8),
            const Text('Podés descargar o imprimir el recibo del cobro.'),
          ],
        ),
        actions: [
          TextButton(
            key: const Key('btn_cerrar_cobro'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cerrar'),
          ),
          FilledButton.icon(
            key: const Key('btn_descargar_imprimir_recibo'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Descargar / Imprimir Recibo'),
          ),
        ],
      ),
    );

    if (imprimir == true) {
      await _imprimirRecibo(orden);
    }
  }

  Future<void> _imprimirRecibo(OrdenDeCobro orden) async {
    try {
      final mascota =
          await ref.read(mascotaByIdProvider(widget.mascotaId).future);
      final propietario = await ref
          .read(getPropietarioByIdProvider(orden.propietarioId).future);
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
        _mostrarMensaje(
          'No se pudo generar el recibo: '
          '${ErrorFormatter.toUserMessage(error)}',
        );
      }
    }
  }

  /// Emite el comprobante ARCA de la orden y persiste sus datos fiscales en
  /// `ordenes_cobro`. Devuelve la orden actualizada con CAE/número.
  Future<OrdenDeCobro> _emitirComprobanteFiscal(
    OrdenDeCobro orden,
    List<OrdenCobroItem> items,
    String propietarioId,
  ) async {
    final arcaConfig = ref.read(arcaConfigProvider);
    if (!arcaConfig.configurada) {
      throw const CobroValidationException(
        'ARCA no está configurado para emitir comprobantes fiscales',
      );
    }

    final ordenId = orden.id;
    if (ordenId == null || ordenId.isEmpty) {
      throw const CobroValidationException(
        'La orden no tiene identificador para guardar el comprobante fiscal',
      );
    }

    final propietario =
        await ref.read(getPropietarioByIdProvider(propietarioId).future);
    final draft = ref.read(arcaDraftBuilderProvider).build(
          lineas: [
            for (final item in items)
              ArcaLineaVenta(
                descripcion: item.descripcion,
                cantidad: item.cantidad,
                precioUnitarioFinal: item.precioUnitario,
                alicuotaIva: 21,
              ),
          ],
          propietario: propietario,
          observaciones: 'Cobro $ordenId',
        );

    final resultado =
        await ref.read(arcaComprobanteServiceProvider).solicitarCae(draft);

    return ref.read(registrarComprobanteFiscalOrdenUseCaseProvider).call(
          ordenId: ordenId,
          cae: resultado.cae,
          caeVencimiento: resultado.caeVencimiento,
          puntoVenta: resultado.puntoVenta,
          numeroComprobante: resultado.numeroComprobante,
        );
  }

  Future<void> _registrarPago() async {
    final usuario = ref.read(usuarioActualProvider);
    if (usuario == null) {
      _mostrarMensaje('No hay un usuario autenticado para registrar el cobro');
      return;
    }

    final items = <OrdenCobroItem>[];
    for (final concepto in _conceptos) {
      final descripcion = concepto.descripcion.text.trim();
      if (descripcion.isEmpty) {
        _mostrarMensaje('Todos los conceptos deben tener una descripción');
        return;
      }
      if (concepto.precioValor < 0) {
        _mostrarMensaje('El precio de un concepto no puede ser negativo');
        return;
      }
      items.add(
        OrdenCobroItem(
          tipo: concepto.tipo,
          descripcion: descripcion,
          cantidad: concepto.cantidad,
          precioUnitario: concepto.precioValor,
        ),
      );
    }

    if (items.isEmpty) {
      _mostrarMensaje('Agregá al menos un concepto para cobrar');
      return;
    }
    final total = items.fold<double>(
      0,
      (suma, item) => suma + item.subtotal,
    );
    if (total <= 0) {
      _mostrarMensaje('El total del cobro debe ser mayor a cero');
      return;
    }

    setState(() => _guardando = true);
    try {
      final propietarioId = widget.propietarioId ??
          (await ref.read(mascotaByIdProvider(widget.mascotaId).future))
              ?.propietarioId;
      if (propietarioId == null || propietarioId.trim().isEmpty) {
        throw const CobroValidationException(
          'No se pudo resolver el propietario de la mascota',
        );
      }

      final observaciones = _observacionesController.text.trim();

      final orden = await ref.read(registrarCobroUseCaseProvider).call(
            usuarioId: usuario.id,
            propietarioId: propietarioId,
            items: items,
            medioPago: _medioPago,
            turnoId: widget.turnoId,
            consultaId: widget.consultaId,
            mascotaId: widget.mascotaId,
            observaciones: observaciones.isEmpty ? null : observaciones,
            concepto: widget.titulo,
          );

      // Si el usuario pidió factura ARCA, se emite el comprobante y sus datos
      // fiscales (CAE, vencimiento, punto de venta y número) se persisten en la
      // propia orden de cobro para poder reimprimir el recibo como comprobante.
      Object? errorArca;
      var ordenFinal = orden;
      if (_emitirArca) {
        try {
          ordenFinal = await _emitirComprobanteFiscal(orden, items, propietarioId);
        } catch (error) {
          errorArca = error;
        }
      }

      if (!mounted) return;
      ref.invalidate(sesionCajaActivaProvider);
      ref.invalidate(arqueoSesionActivaProvider);
      final consultaId = widget.consultaId;
      if (consultaId != null) {
        ref.invalidate(ordenesCobroByConsultaProvider(consultaId));
      }
      final turnoId = widget.turnoId;
      if (turnoId != null) {
        ref.invalidate(ordenesCobroByTurnoProvider(turnoId));
      }
      ref.invalidate(ordenesCobroRecientesProvider);

      if (errorArca != null) {
        _mostrarMensaje(
          'El cobro se registró, pero falló la emisión ARCA: '
          '${ErrorFormatter.toUserMessage(errorArca)}',
        );
      }

      await _mostrarReciboRegistrado(ordenFinal);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        _mostrarMensaje(ErrorFormatter.toUserMessage(error));
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mascotaAsync = ref.watch(mascotaByIdProvider(widget.mascotaId));
    final sesionAsync = ref.watch(sesionCajaActivaProvider);
    final arcaConfig = ref.watch(arcaConfigProvider);
    final colors = Theme.of(context).extension<VeteColors>()!;
    final mascotaNombre = mascotaAsync.valueOrNull?.nombre ?? widget.mascotaId;

    return Scaffold(
      appBar: VeteAppBar(title: widget.titulo),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(VeteSpacing.lg),
          children: [
            VeteCard(
              padding: const EdgeInsets.all(VeteSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mascota',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    mascotaNombre,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (widget.consultaId != null || widget.turnoId != null) ...[
                    const SizedBox(height: VeteSpacing.sm),
                    Text(
                      widget.consultaId != null
                          ? 'Origen: consulta'
                          : 'Origen: turno',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            if (sesionAsync.hasValue && sesionAsync.valueOrNull == null) ...[
              const SizedBox(height: VeteSpacing.md),
              Container(
                padding: const EdgeInsets.all(VeteSpacing.md),
                decoration: BoxDecoration(
                  color: colors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(VeteRadii.md),
                  border: Border.all(color: colors.warning),
                ),
                child: Text(
                  'No hay una sesión de caja abierta. Abrí la caja antes de '
                  'registrar un cobro.',
                  style: TextStyle(color: colors.warning),
                ),
              ),
            ],
            const SizedBox(height: VeteSpacing.lg),
            Text('Conceptos', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: VeteSpacing.sm),
            for (var index = 0; index < _conceptos.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: VeteSpacing.md),
                child: _ConceptoCard(
                  key: ObjectKey(_conceptos[index]),
                  concepto: _conceptos[index],
                  onQuitar: _conceptos.length > 1
                      ? () => _quitarConcepto(index)
                      : null,
                  onChanged: () => setState(() {}),
                ),
              ),
            OutlinedButton.icon(
              key: const Key('btn_agregar_concepto'),
              onPressed: _agregarConcepto,
              icon: const Icon(Icons.add),
              label: const Text('Agregar concepto'),
            ),
            const SizedBox(height: VeteSpacing.lg),
            DropdownButtonFormField<MedioPago>(
              key: const Key('field_medio_pago'),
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
              onChanged: (valor) {
                if (valor != null) setState(() => _medioPago = valor);
              },
            ),
            if (arcaConfig.configurada) ...[
              const SizedBox(height: VeteSpacing.lg),
              SwitchListTile(
                key: const Key('switch_emitir_arca'),
                value: _emitirArca,
                onChanged: _guardando
                    ? null
                    : (valor) => setState(() => _emitirArca = valor),
                title: const Text('Emitir factura ARCA'),
                subtitle: const Text(
                  'Genera el comprobante fiscal y guarda CAE, vencimiento, '
                  'punto de venta y número en el recibo.',
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ],
            const SizedBox(height: VeteSpacing.lg),
            TextField(
              key: const Key('field_observaciones_cobro'),
              controller: _observacionesController,
              decoration: const InputDecoration(
                labelText: 'Observaciones (opcional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: VeteSpacing.lg),
            VeteCard(
              padding: const EdgeInsets.all(VeteSpacing.lg),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '\$ ${_total.toStringAsFixed(2)}',
                    key: const Key('cobro_total'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            ),
            const SizedBox(height: VeteSpacing.xl),
            FilledButton.icon(
              key: const Key('btn_registrar_pago'),
              onPressed: _guardando ? null : _registrarPago,
              icon: _guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.payments_outlined),
              label: Text(_guardando ? 'Registrando...' : 'Registrar pago'),
            ),
            const SizedBox(height: VeteSpacing.md),
            OutlinedButton(
              key: const Key('btn_cancelar_cobro'),
              onPressed:
                  _guardando ? null : () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConceptoCard extends StatelessWidget {
  final _ConceptoForm concepto;
  final VoidCallback? onQuitar;
  final VoidCallback onChanged;

  const _ConceptoCard({
    super.key,
    required this.concepto,
    required this.onQuitar,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return VeteCard(
      padding: const EdgeInsets.all(VeteSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<TipoConceptoCobro>(
                  initialValue: concepto.tipo,
                  decoration: const InputDecoration(
                    labelText: 'Tipo',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final tipo in TipoConceptoCobro.values)
                      DropdownMenuItem(
                        value: tipo,
                        child: Text(tipo.label),
                      ),
                  ],
                  onChanged: (valor) {
                    if (valor == null) return;
                    concepto.tipo = valor;
                    onChanged();
                  },
                ),
              ),
              if (onQuitar != null) ...[
                const SizedBox(width: VeteSpacing.sm),
                IconButton(
                  tooltip: 'Quitar concepto',
                  onPressed: onQuitar,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ],
          ),
          const SizedBox(height: VeteSpacing.sm),
          TextFormField(
            key: const Key('field_concepto_descripcion'),
            controller: concepto.descripcion,
            decoration: const InputDecoration(
              labelText: 'Descripción',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => onChanged(),
          ),
          const SizedBox(height: VeteSpacing.sm),
          Row(
            children: [
              SizedBox(
                width: 92,
                child: TextFormField(
                  controller: concepto.cantidadController,
                  decoration: const InputDecoration(
                    labelText: 'Cantidad',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => onChanged(),
                ),
              ),
              const SizedBox(width: VeteSpacing.sm),
              Expanded(
                child: TextFormField(
                  controller: concepto.precio,
                  decoration: const InputDecoration(
                    labelText: 'Precio unitario',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => onChanged(),
                ),
              ),
            ],
          ),
          const SizedBox(height: VeteSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: Text('Subtotal: \$ ${concepto.subtotal.toStringAsFixed(2)}'),
          ),
        ],
      ),
    );
  }
}

class _ConceptoForm {
  _ConceptoForm({
    required this.tipo,
    String descripcion = '',
    double precio = 0,
    int cantidad = 1,
  })  : descripcion = TextEditingController(text: descripcion),
        precio = TextEditingController(text: _formatearPrecio(precio)),
        cantidadController = TextEditingController(text: '$cantidad');

  factory _ConceptoForm.honorarios() {
    return _ConceptoForm(
      tipo: TipoConceptoCobro.honorarios,
      descripcion: 'Honorarios profesionales',
    );
  }

  factory _ConceptoForm.fromItem(OrdenCobroItem item) {
    return _ConceptoForm(
      tipo: item.tipo,
      descripcion: item.descripcion,
      precio: item.precioUnitario,
      cantidad: item.cantidad,
    );
  }

  TipoConceptoCobro tipo;
  final TextEditingController descripcion;
  final TextEditingController precio;
  final TextEditingController cantidadController;

  int get cantidad {
    final valor = int.tryParse(cantidadController.text.trim()) ?? 1;
    return valor <= 0 ? 1 : valor;
  }

  double get precioValor {
    final texto = precio.text.trim().replaceAll(',', '.');
    return double.tryParse(texto) ?? 0;
  }

  double get subtotal => cantidad * precioValor;

  void dispose() {
    descripcion.dispose();
    precio.dispose();
    cantidadController.dispose();
  }
}

String _formatearPrecio(double valor) => valor.toStringAsFixed(2);
