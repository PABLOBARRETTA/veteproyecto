import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/ui/permisos_ui.dart';

import '../../domain/entities/medicamento.dart';
import '../../domain/services/ajuste_masivo_precios.dart';

class AjusteMasivoResultado {
  const AjusteMasivoResultado({
    required this.laboratorio,
    required this.ajuste,
    required this.preview,
  });

  final String laboratorio;
  final AjustePrecio ajuste;
  final List<AjustePrecioPreview> preview;
}

class AjusteMasivoPreciosDialog extends StatefulWidget {
  const AjusteMasivoPreciosDialog({
    super.key,
    required this.medicamentos,
    required this.puedeGuardar,
  });

  final List<Medicamento> medicamentos;
  final bool puedeGuardar;

  @override
  State<AjusteMasivoPreciosDialog> createState() =>
      _AjusteMasivoPreciosDialogState();
}

class _AjusteMasivoPreciosDialogState
    extends State<AjusteMasivoPreciosDialog> {
  late final List<String> _laboratorios;
  String? _laboratorio;
  TipoAjustePrecio _tipo = TipoAjustePrecio.porcentaje;
  final _valorController = TextEditingController();
  String? _error;

  static final NumberFormat _formato = NumberFormat.currency(
    locale: 'es_AR',
    symbol: r'$',
  );

  @override
  void initState() {
    super.initState();
    _laboratorios = AjusteMasivoPrecios.laboratoriosDisponibles(
      widget.medicamentos,
    );
    if (_laboratorios.isNotEmpty) _laboratorio = _laboratorios.first;
  }

  @override
  void dispose() {
    _valorController.dispose();
    super.dispose();
  }

  AjustePrecio? get _ajuste {
    if (_laboratorio == null) return null;
    final valor = double.tryParse(
      _valorController.text.trim().replaceAll(',', '.'),
    );
    if (valor == null || valor == 0) return null;
    if (_tipo == TipoAjustePrecio.porcentaje && valor <= -100) return null;
    return _tipo == TipoAjustePrecio.porcentaje
        ? AjustePrecio.porcentaje(valor)
        : AjustePrecio.montoFijo(valor);
  }

  List<AjustePrecioPreview> get _preview {
    final ajuste = _ajuste;
    final laboratorio = _laboratorio;
    if (ajuste == null || laboratorio == null) return const [];
    return AjusteMasivoPrecios.calcularPreview(
      widget.medicamentos,
      laboratorio: laboratorio,
      ajuste: ajuste,
    );
  }

  String? _validar() {
    if (_laboratorio == null) return 'Seleccione un laboratorio';
    final valor = double.tryParse(
      _valorController.text.trim().replaceAll(',', '.'),
    );
    if (valor == null || valor == 0) {
      return 'Ingrese un valor de ajuste distinto de cero';
    }
    if (_tipo == TipoAjustePrecio.porcentaje && valor <= -100) {
      return 'El descuento porcentual no puede ser igual o mayor al 100%';
    }
    if (_preview.isEmpty) {
      return 'No hay medicamentos activos para ese laboratorio';
    }
    return null;
  }

  void _aplicar() {
    if (!widget.puedeGuardar) {
      mostrarAccionDenegada(context);
      return;
    }
    final error = _validar();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(
      AjusteMasivoResultado(
        laboratorio: _laboratorio!,
        ajuste: _ajuste!,
        preview: _preview,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = _preview;
    final totalAnterior = AjusteMasivoPrecios.total(preview, nuevo: false);
    final totalNuevo = AjusteMasivoPrecios.total(preview, nuevo: true);

    return AlertDialog(
      title: const Text('Ajuste masivo por laboratorio'),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                key: const Key('ajuste-masivo-laboratorio'),
                initialValue: _laboratorio,
                decoration: const InputDecoration(
                  labelText: 'Laboratorio',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final laboratorio in _laboratorios)
                    DropdownMenuItem<String>(
                      value: laboratorio,
                      child: Text(laboratorio),
                    ),
                ],
                onChanged: (valor) => setState(() {
                  _laboratorio = valor;
                  _error = null;
                }),
              ),
              const SizedBox(height: 12),
              RadioGroup<TipoAjustePrecio>(
                groupValue: _tipo,
                onChanged: (valor) => setState(() {
                  if (valor != null) _tipo = valor;
                  _error = null;
                }),
                child: Column(
                  children: [
                    RadioListTile<TipoAjustePrecio>(
                      key: const Key('ajuste-masivo-tipo-porcentaje'),
                      title: const Text('Porcentaje (%)'),
                      value: TipoAjustePrecio.porcentaje,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    RadioListTile<TipoAjustePrecio>(
                      key: const Key('ajuste-masivo-tipo-monto'),
                      title: const Text(r'Monto fijo ($)'),
                      value: TipoAjustePrecio.montoFijo,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
              TextField(
                key: const Key('ajuste-masivo-valor'),
                controller: _valorController,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: _tipo == TipoAjustePrecio.porcentaje
                      ? 'Ajuste % (+ aumento / - descuento)'
                      : r'Ajuste $ (+ aumento / - descuento)',
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() => _error = null),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                'Vista previa (${preview.length} medicamentos)',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                key: const Key('ajuste-masivo-preview'),
                height: 220,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: theme.colorScheme.surfaceContainerHighest,
                ),
                child: preview.isEmpty
                    ? const Center(
                        child: Text('Ingrese un ajuste para ver la vista previa'),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(8),
                        itemCount: preview.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = preview[index];
                          return Row(
                            children: [
                              Expanded(child: Text(item.medicamento.nombre)),
                              const SizedBox(width: 8),
                              Text(_formato.format(item.precioAnterior)),
                              const Icon(Icons.arrow_forward, size: 16),
                              Text(
                                _formato.format(item.precioNuevo),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
              if (preview.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Total actual: ${_formato.format(totalAnterior)}  →  Total nuevo: ${_formato.format(totalNuevo)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('ajuste-masivo-aplicar'),
          onPressed: _aplicar,
          child: const Text('Aplicar ajuste'),
        ),
      ],
    );
  }
}
