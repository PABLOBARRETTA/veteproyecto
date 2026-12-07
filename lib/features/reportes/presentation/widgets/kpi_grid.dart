import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/responsive_breakpoints.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_card.dart';
import 'package:veteproyecto/features/reportes/domain/models/resumen_dashboard.dart';

/// Grilla responsive con las 7 tarjetas de KPI del período (REQ-103).
///
/// Columnas: 2 en móvil, 3 en tablet y 4 en desktop. Siempre muestra el valor
/// numérico, incluido `0`, sin estados vacíos ni errores.
class KpiGrid extends StatelessWidget {
  final ResumenDashboard resumen;

  const KpiGrid({super.key, required this.resumen});

  @override
  Widget build(BuildContext context) {
    final crossAxisCount = context.isMobile
        ? 2
        : context.isTablet
            ? 3
            : 4;

    final tarjetas = <Widget>[
      _KpiTarjeta(
        key: const Key('kpi_pacientes_activos'),
        etiqueta: 'Pacientes activos',
        valor: resumen.pacientesActivos,
        icono: Icons.pets_outlined,
      ),
      _KpiTarjeta(
        key: const Key('kpi_pacientes_nuevos'),
        etiqueta: 'Pacientes nuevos',
        valor: resumen.pacientesNuevos,
        icono: Icons.fiber_new_outlined,
      ),
      _KpiTarjeta(
        key: const Key('kpi_consultas'),
        etiqueta: 'Consultas realizadas',
        valor: resumen.consultas,
        icono: Icons.medical_services_outlined,
      ),
      _KpiTarjeta(
        key: const Key('kpi_turnos_atendidos'),
        etiqueta: 'Turnos atendidos',
        valor: resumen.turnosAtendidos,
        icono: Icons.check_circle_outline,
      ),
      _KpiTarjeta(
        key: const Key('kpi_turnos_cancelados'),
        etiqueta: 'Turnos cancelados',
        valor: resumen.turnosCancelados,
        icono: Icons.cancel_outlined,
      ),
      _KpiTarjeta(
        key: const Key('kpi_turnos_ausentes'),
        etiqueta: 'Turnos ausentes',
        valor: resumen.turnosAusentes,
        icono: Icons.person_off_outlined,
      ),
      _KpiTarjeta(
        key: const Key('kpi_vacunas'),
        etiqueta: 'Vacunas aplicadas',
        valor: resumen.vacunasAplicadas,
        icono: Icons.vaccines_outlined,
      ),
    ];

    return GridView.count(
      key: const Key('kpi_grid'),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: VeteSpacing.sm,
      mainAxisSpacing: VeteSpacing.sm,
      childAspectRatio: 1.6,
      children: tarjetas,
    );
  }
}

class _KpiTarjeta extends StatelessWidget {
  final String etiqueta;
  final int valor;
  final IconData icono;

  const _KpiTarjeta({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.icono,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;

    return VeteCard(
      padding: const EdgeInsets.all(VeteSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icono, size: 18, color: colors.accent),
              const SizedBox(width: VeteSpacing.xs),
              Expanded(
                child: Text(
                  etiqueta,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: colors.textSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Text(
            '$valor',
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
