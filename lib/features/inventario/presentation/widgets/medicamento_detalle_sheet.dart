import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/inventario/domain/entities/medicamento.dart';

/// Abre la ficha completa de un medicamento.
///
/// En pantallas angostas usa una hoja inferior desplazable (bottom sheet); en
/// pantallas anchas un diálogo centrado. En ambos casos se muestran todos los
/// datos sin recortar textos: los valores largos se envuelven (softWrap) y no
/// tienen límite de líneas.
Future<void> mostrarDetalleMedicamento(
  BuildContext context, {
  required Medicamento medicamento,
  required bool puedeVerCostos,
}) {
  final esAngosto = MediaQuery.sizeOf(context).width < 700;

  if (esAngosto) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (context, scrollController) => MedicamentoDetalleSheet(
          medicamento: medicamento,
          puedeVerCostos: puedeVerCostos,
          scrollController: scrollController,
        ),
      ),
    );
  }

  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: MedicamentoDetalleSheet(
          medicamento: medicamento,
          puedeVerCostos: puedeVerCostos,
        ),
      ),
    ),
  );
}

/// Contenido de la ficha de un medicamento.
///
/// Reutilizable tanto dentro del bottom sheet como del diálogo. Acepta un
/// [scrollController] opcional para integrarse con [DraggableScrollableSheet].
class MedicamentoDetalleSheet extends StatelessWidget {
  final Medicamento medicamento;
  final bool puedeVerCostos;
  final ScrollController? scrollController;

  const MedicamentoDetalleSheet({
    super.key,
    required this.medicamento,
    required this.puedeVerCostos,
    this.scrollController,
  });

  static final NumberFormat _formato = NumberFormat.currency(
    locale: 'es_AR',
    symbol: r'$',
  );

  double get _margen {
    if (medicamento.costoNeto <= 0) return 0;
    return ((medicamento.precio - medicamento.costoNeto) /
            medicamento.costoNeto) *
        100;
  }

  String _texto(String? valor) {
    final limpio = valor?.trim() ?? '';
    return limpio.isEmpty ? '-' : limpio;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fecha = medicamento.fechaVencimiento;

    return ListView(
      controller: scrollController,
      shrinkWrap: scrollController == null,
      padding: const EdgeInsets.all(VeteSpacing.lg),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                medicamento.nombre,
                softWrap: true,
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(width: VeteSpacing.sm),
            VeteChip(
              label: medicamento.activo ? 'Activo' : 'Inactivo',
              type: medicamento.activo ? ChipType.success : ChipType.error,
            ),
          ],
        ),
        if (_texto(medicamento.descripcion) != '-') ...[
          const SizedBox(height: VeteSpacing.sm),
          Text(
            medicamento.descripcion!.trim(),
            softWrap: true,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.extension<VeteColors>()!.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: VeteSpacing.md),
        const Divider(),
        _Dato(etiqueta: 'Laboratorio', valor: _texto(medicamento.laboratorio)),
        _Dato(etiqueta: 'Presentación', valor: _texto(medicamento.presentacion)),
        _Dato(etiqueta: 'Código de barras', valor: _texto(medicamento.codigoBarras)),
        _Dato(
          etiqueta: 'Vencimiento',
          valor: fecha == null ? '-' : DateFormat('dd/MM/yyyy').format(fecha),
        ),
        _Dato(etiqueta: 'Stock actual', valor: '${medicamento.stock}'),
        _Dato(etiqueta: 'Stock mínimo', valor: '${medicamento.stockMinimo}'),
        const Divider(),
        if (puedeVerCostos) ...[
          _Dato(
            etiqueta: 'Costo neto',
            valor: _formato.format(medicamento.costoNeto),
          ),
          _Dato(
            etiqueta: 'Flete',
            valor: '${medicamento.porcentajeFlete.toStringAsFixed(1)} %',
          ),
          _Dato(
            etiqueta: 'Ganancia',
            valor: '${medicamento.porcentajeGanancia.toStringAsFixed(1)} %',
          ),
          _Dato(
            etiqueta: 'IVA',
            valor: '${medicamento.alicuotaIva.toStringAsFixed(1)} %',
          ),
          _Dato(
            etiqueta: 'Ingresos Brutos',
            valor:
                '${medicamento.porcentajeIngresosBrutos.toStringAsFixed(1)} %',
          ),
          _Dato(etiqueta: 'Margen', valor: '${_margen.toStringAsFixed(1)} %'),
        ],
        _Dato(
          etiqueta: 'Precio de venta',
          valor: _formato.format(medicamento.precio),
          destacado: true,
        ),
      ],
    );
  }
}

class _Dato extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final bool destacado;

  const _Dato({
    required this.etiqueta,
    required this.valor,
    this.destacado = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VeteSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              etiqueta,
              softWrap: true,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: VeteSpacing.md),
          Expanded(
            flex: 3,
            child: Text(
              valor,
              softWrap: true,
              textAlign: TextAlign.end,
              style: (destacado
                      ? theme.textTheme.titleMedium
                      : theme.textTheme.bodyMedium)
                  ?.copyWith(
                fontWeight: destacado ? FontWeight.w700 : FontWeight.w500,
                color: destacado ? colors.textPrimary : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
