import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/utils/date_formatters.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';
import 'package:veteproyecto/features/reportes/presentation/providers/reportes_provider.dart';

/// Selector de período del dashboard (REQ-101).
///
/// Chips horizontales con los presets y un chip "Personalizado" que abre
/// `showDateRangePicker`. Permanece usable en los estados de carga, vacío y
/// error (REQ-108).
class PeriodoSelector extends ConsumerWidget {
  const PeriodoSelector({super.key});

  static const _presets = <(PresetPeriodo, String)>[
    (PresetPeriodo.mesActual, 'Mes actual'),
    (PresetPeriodo.ultimos3Meses, 'Últimos 3 meses'),
    (PresetPeriodo.ultimos6Meses, 'Últimos 6 meses'),
    (PresetPeriodo.ultimos12Meses, 'Últimos 12 meses'),
    (PresetPeriodo.personalizado, 'Personalizado'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periodo = ref.watch(periodoReporteProvider);
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: VeteSpacing.md),
          child: Row(
            children: [
              for (final (preset, label) in _presets)
                Padding(
                  padding: const EdgeInsets.only(right: VeteSpacing.sm),
                  child: ChoiceChip(
                    key: Key('periodo_chip_${preset.name}'),
                    label: Text(label),
                    selected: periodo.preset == preset,
                    onSelected: (_) => _seleccionar(
                      context: context,
                      ref: ref,
                      periodoActual: periodo,
                      preset: preset,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            VeteSpacing.md,
            VeteSpacing.xs,
            VeteSpacing.md,
            0,
          ),
          child: Text(
            '${DateFormatters.formatDate(periodo.inicio)} – '
            '${DateFormatters.formatDate(periodo.fin.subtract(const Duration(days: 1)))}',
            key: const Key('periodo_rango_visible'),
            style: theme.textTheme.bodySmall
                ?.copyWith(color: colors.textSecondary),
          ),
        ),
      ],
    );
  }

  Future<void> _seleccionar({
    required BuildContext context,
    required WidgetRef ref,
    required PeriodoReporte periodoActual,
    required PresetPeriodo preset,
  }) async {
    if (preset == PresetPeriodo.personalizado) {
      await _elegirPersonalizado(context, ref, periodoActual);
      return;
    }
    ref.read(periodoReporteProvider.notifier).state = _periodoPara(preset);
  }

  Future<void> _elegirPersonalizado(
    BuildContext context,
    WidgetRef ref,
    PeriodoReporte periodoActual,
  ) async {
    final ahora = DateTime.now();
    final rango = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(ahora.year + 5, 12, 31),
      initialDateRange: DateTimeRange(
        start: periodoActual.inicio,
        end: periodoActual.fin.subtract(const Duration(days: 1)),
      ),
      helpText: 'Seleccionar período',
      saveText: 'Aplicar',
    );
    if (rango == null) return;

    try {
      ref.read(periodoReporteProvider.notifier).state =
          PeriodoReporte.personalizado(rango.start, rango.end);
    } on ArgumentError {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La fecha final no puede ser anterior a la inicial'),
        ),
      );
    }
  }

  PeriodoReporte _periodoPara(PresetPeriodo preset) {
    switch (preset) {
      case PresetPeriodo.mesActual:
        return PeriodoReporte.mesActual();
      case PresetPeriodo.ultimos3Meses:
        return PeriodoReporte.ultimosMeses(3);
      case PresetPeriodo.ultimos6Meses:
        return PeriodoReporte.ultimosMeses(6);
      case PresetPeriodo.ultimos12Meses:
        return PeriodoReporte.ultimosMeses(12);
      case PresetPeriodo.personalizado:
        throw StateError('El período personalizado se elige con el picker');
    }
  }
}
