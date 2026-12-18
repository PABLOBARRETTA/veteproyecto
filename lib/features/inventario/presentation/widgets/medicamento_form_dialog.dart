import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/ui/permisos_ui.dart';
import 'package:veteproyecto/features/inventario/domain/entities/medicamento.dart';
import 'package:veteproyecto/features/inventario/domain/services/calculadora_precio_medicamento.dart';

class MedicamentoFormDialog extends StatefulWidget {
  final Medicamento? medicamento;
  final bool puedeVerCostos;
  final bool puedeGuardar;

  const MedicamentoFormDialog({
    super.key,
    this.medicamento,
    required this.puedeVerCostos,
    required this.puedeGuardar,
  });

  @override
  State<MedicamentoFormDialog> createState() => _MedicamentoFormDialogState();
}

class _MedicamentoFormDialogState extends State<MedicamentoFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreController;
  late final TextEditingController _descripcionController;
  late final TextEditingController _laboratorioController;
  late final TextEditingController _presentacionController;
  late final TextEditingController _codigoBarrasController;
  late final TextEditingController _costoNetoController;
  late final TextEditingController _fleteController;
  late final TextEditingController _gananciaController;
  late final TextEditingController _ivaController;
  late final TextEditingController _iibbController;
  late final TextEditingController _stockController;
  late final TextEditingController _stockMinimoController;
  late final FocusNode _codigoBarrasFocusNode;
  late final FocusNode _stockFocusNode;
  DateTime? _fechaVencimiento;

  static final NumberFormat _formato = NumberFormat.currency(
    locale: 'es_AR',
    symbol: r'$',
  );

  @override
  void initState() {
    super.initState();
    final medicamento = widget.medicamento;
    _nombreController = TextEditingController(text: medicamento?.nombre ?? '');
    _descripcionController =
        TextEditingController(text: medicamento?.descripcion ?? '');
    _laboratorioController =
        TextEditingController(text: medicamento?.laboratorio ?? '');
    _presentacionController =
        TextEditingController(text: medicamento?.presentacion ?? '');
    _codigoBarrasController =
        TextEditingController(text: medicamento?.codigoBarras ?? '');
    _codigoBarrasFocusNode = FocusNode();
    _stockFocusNode = FocusNode();
    _costoNetoController = TextEditingController(
      text: _textoNumero(medicamento?.costoNeto ?? 0),
    );
    _fleteController = TextEditingController(
      text: _textoNumero(medicamento?.porcentajeFlete ?? 0),
    );
    _gananciaController = TextEditingController(
      text: _textoNumero(medicamento?.porcentajeGanancia ?? 0),
    );
    _ivaController = TextEditingController(
      text: _textoNumero(medicamento?.alicuotaIva ?? 21),
    );
    _iibbController = TextEditingController(
      text: _textoNumero(medicamento?.porcentajeIngresosBrutos ?? 0),
    );
    _stockController =
        TextEditingController(text: '${medicamento?.stock ?? 0}');
    _stockMinimoController =
        TextEditingController(text: '${medicamento?.stockMinimo ?? 0}');
    _fechaVencimiento = medicamento?.fechaVencimiento;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _codigoBarrasFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    _laboratorioController.dispose();
    _presentacionController.dispose();
    _codigoBarrasController.dispose();
    _costoNetoController.dispose();
    _fleteController.dispose();
    _gananciaController.dispose();
    _ivaController.dispose();
    _iibbController.dispose();
    _stockController.dispose();
    _stockMinimoController.dispose();
    _codigoBarrasFocusNode.dispose();
    _stockFocusNode.dispose();
    super.dispose();
  }

  String _textoNumero(double valor) =>
      valor == valor.roundToDouble() ? valor.toStringAsFixed(0) : '$valor';

  double _numero(String valor) =>
      double.tryParse(valor.trim().replaceAll(',', '.')) ?? 0;

  int _entero(String valor) => int.tryParse(valor.trim()) ?? 0;

  String? _validarNombre(String? valor) {
    if (valor == null || valor.trim().isEmpty) {
      return 'El nombre es obligatorio';
    }
    return null;
  }

  String? _validarNumero(String? valor, String etiqueta) {
    if (valor == null || valor.trim().isEmpty) return null;
    final numero = double.tryParse(valor.trim().replaceAll(',', '.'));
    if (numero == null) return '$etiqueta debe ser un número';
    if (numero < 0) return '$etiqueta no puede ser negativo';
    return null;
  }

  String? _validarEntero(String? valor, String etiqueta) {
    if (valor == null || valor.trim().isEmpty) return null;
    final numero = int.tryParse(valor.trim());
    if (numero == null) return '$etiqueta debe ser un número entero';
    if (numero < 0) return '$etiqueta no puede ser negativo';
    return null;
  }

  double get _costoNeto => _numero(_costoNetoController.text);
  double get _porcentajeFlete => _numero(_fleteController.text);
  double get _porcentajeGanancia => _numero(_gananciaController.text);
  double get _alicuotaIva => _numero(_ivaController.text);
  double get _porcentajeIibb => _numero(_iibbController.text);

  double get _precioPreview => CalculadoraPrecioMedicamento.calcular(
        costoNeto: _costoNeto,
        porcentajeFlete: _porcentajeFlete,
        porcentajeGanancia: _porcentajeGanancia,
        alicuotaIva: _alicuotaIva,
        porcentajeIngresosBrutos: _porcentajeIibb,
      );

  double get _baseImponible {
    final conFlete = _costoNeto * (1 + _porcentajeFlete / 100);
    return conFlete * (1 + _porcentajeGanancia / 100);
  }

  double get _margenPreview =>
      _costoNeto <= 0 ? 0 : ((_precioPreview - _costoNeto) / _costoNeto) * 100;

  Future<void> _elegirVencimiento() async {
    final ahora = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaVencimiento ?? ahora,
      firstDate: DateTime(2020),
      lastDate: ahora.add(const Duration(days: 3650)),
    );
    if (fecha != null && mounted) {
      setState(() => _fechaVencimiento = fecha);
    }
  }

  void _guardar() {
    if (!widget.puedeGuardar) {
      mostrarAccionDenegada(context);
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final anterior = widget.medicamento;
    final datos = (
      nombre: _nombreController.text.trim(),
      descripcion: _descripcionController.text.trim(),
      laboratorio: _laboratorioController.text.trim(),
      presentacion: _presentacionController.text.trim(),
      codigoBarras: _codigoBarrasController.text.trim(),
      costoNeto:
          widget.puedeVerCostos ? _costoNeto : (anterior?.costoNeto ?? 0),
      porcentajeFlete: widget.puedeVerCostos
          ? _porcentajeFlete
          : (anterior?.porcentajeFlete ?? 0),
      porcentajeGanancia: widget.puedeVerCostos
          ? _porcentajeGanancia
          : (anterior?.porcentajeGanancia ?? 0),
      alicuotaIva:
          widget.puedeVerCostos ? _alicuotaIva : (anterior?.alicuotaIva ?? 21),
      porcentajeIngresosBrutos: widget.puedeVerCostos
          ? _porcentajeIibb
          : (anterior?.porcentajeIngresosBrutos ?? 0),
      stock: _entero(_stockController.text),
      stockMinimo: _entero(_stockMinimoController.text),
      fechaVencimiento: _fechaVencimiento,
    );

    final medicamento = anterior == null
        ? Medicamento.create(
            nombre: datos.nombre,
            descripcion: datos.descripcion.isEmpty ? null : datos.descripcion,
            laboratorio: datos.laboratorio.isEmpty ? null : datos.laboratorio,
            presentacion:
                datos.presentacion.isEmpty ? null : datos.presentacion,
            codigoBarras:
                datos.codigoBarras.isEmpty ? null : datos.codigoBarras,
            costoNeto: datos.costoNeto,
            porcentajeFlete: datos.porcentajeFlete,
            porcentajeGanancia: datos.porcentajeGanancia,
            alicuotaIva: datos.alicuotaIva,
            porcentajeIngresosBrutos: datos.porcentajeIngresosBrutos,
            stock: datos.stock,
            stockMinimo: datos.stockMinimo,
            fechaVencimiento: datos.fechaVencimiento,
          )
        : anterior.copyWith(
            nombre: datos.nombre,
            descripcion: datos.descripcion.isEmpty ? null : datos.descripcion,
            laboratorio: datos.laboratorio.isEmpty ? null : datos.laboratorio,
            presentacion:
                datos.presentacion.isEmpty ? null : datos.presentacion,
            codigoBarras:
                datos.codigoBarras.isEmpty ? null : datos.codigoBarras,
            costoNeto: datos.costoNeto,
            porcentajeFlete: datos.porcentajeFlete,
            porcentajeGanancia: datos.porcentajeGanancia,
            alicuotaIva: datos.alicuotaIva,
            porcentajeIngresosBrutos: datos.porcentajeIngresosBrutos,
            stock: datos.stock,
            stockMinimo: datos.stockMinimo,
            fechaVencimiento: datos.fechaVencimiento,
          );

    Navigator.of(context).pop(medicamento);
  }

  Widget _campoTexto({
    required String key,
    required String label,
    required TextEditingController controller,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    void Function(String)? onChanged,
    FocusNode? focusNode,
    bool autofocus = false,
    TextInputAction? textInputAction,
    void Function(String)? onFieldSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: Key(key),
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        textInputAction: textInputAction,
        onFieldSubmitted: onFieldSubmitted,
        validator: validator,
        onChanged: onChanged,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final valorPreview = _formato.format(_precioPreview);
    final impuestos = _formato.format(_precioPreview - _baseImponible);
    final margen = _margenPreview.toStringAsFixed(1);

    return AlertDialog(
      title: Text(
        widget.medicamento == null ? 'Nuevo medicamento' : 'Editar medicamento',
      ),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _campoTexto(
                  key: 'medicamento-nombre',
                  label: 'Nombre *',
                  controller: _nombreController,
                  validator: _validarNombre,
                  textInputAction: TextInputAction.next,
                ),
                _campoTexto(
                  key: 'medicamento-descripcion',
                  label: 'Descripción',
                  controller: _descripcionController,
                  textInputAction: TextInputAction.next,
                ),
                _campoTexto(
                  key: 'medicamento-laboratorio',
                  label: 'Laboratorio',
                  controller: _laboratorioController,
                  textInputAction: TextInputAction.next,
                ),
                _campoTexto(
                  key: 'medicamento-presentacion',
                  label: 'Presentación',
                  controller: _presentacionController,
                  textInputAction: TextInputAction.next,
                ),
                _campoTexto(
                  key: 'medicamento-codigo-barras',
                  label: 'Código de barras',
                  controller: _codigoBarrasController,
                  focusNode: _codigoBarrasFocusNode,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  onFieldSubmitted: (_) => _stockFocusNode.requestFocus(),
                ),
                if (widget.puedeVerCostos) ...[
                  const Divider(),
                  _campoTexto(
                    key: 'medicamento-costo-neto',
                    label: 'Costo neto (sin IVA)',
                    controller: _costoNetoController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (valor) => _validarNumero(valor, 'El costo'),
                    onChanged: (_) => setState(() {}),
                  ),
                  _campoTexto(
                    key: 'medicamento-flete',
                    label: 'Flete %',
                    controller: _fleteController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (valor) => _validarNumero(valor, 'El flete'),
                    onChanged: (_) => setState(() {}),
                  ),
                  _campoTexto(
                    key: 'medicamento-ganancia',
                    label: 'Ganancia %',
                    controller: _gananciaController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (valor) => _validarNumero(valor, 'La ganancia'),
                    onChanged: (_) => setState(() {}),
                  ),
                  _campoTexto(
                    key: 'medicamento-iva',
                    label: 'IVA %',
                    controller: _ivaController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (valor) => _validarNumero(valor, 'El IVA'),
                    onChanged: (_) => setState(() {}),
                  ),
                  _campoTexto(
                    key: 'medicamento-iibb',
                    label: 'Ingresos Brutos %',
                    controller: _iibbController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (valor) => _validarNumero(valor, 'IIBB'),
                    onChanged: (_) => setState(() {}),
                  ),
                  Container(
                    key: const Key('costeo-preview'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Precio sugerido: $valorPreview',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text('IVA + IIBB: $impuestos'),
                        Text('Margen sobre costo neto: $margen %'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _campoTexto(
                  key: 'medicamento-stock',
                  label: 'Stock actual',
                  controller: _stockController,
                  focusNode: _stockFocusNode,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  validator: (valor) => _validarEntero(valor, 'El stock'),
                ),
                _campoTexto(
                  key: 'medicamento-stock-minimo',
                  label: 'Stock mínimo',
                  controller: _stockMinimoController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _guardar(),
                  validator: (valor) =>
                      _validarEntero(valor, 'El stock mínimo'),
                ),
                OutlinedButton.icon(
                  onPressed: _elegirVencimiento,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    _fechaVencimiento == null
                        ? 'Fecha de vencimiento (opcional)'
                        : 'Vence: ${DateFormat('dd/MM/yyyy').format(_fechaVencimiento!)}',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('medicamento-guardar'),
          onPressed: _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
