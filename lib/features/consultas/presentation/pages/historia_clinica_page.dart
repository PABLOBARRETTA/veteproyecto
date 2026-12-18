import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/application/state/historia_clinica_notifier.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_detail_page.dart';
import 'package:veteproyecto/features/consultas/presentation/utils/veterinario_nombre.dart';
import 'package:veteproyecto/features/consultas/presentation/widgets/timeline_entry_card.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

class HistoriaClinicaPage extends ConsumerWidget {
  final String mascotaId;

  const HistoriaClinicaPage({
    super.key,
    required this.mascotaId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consultasAsync = ref.watch(consultasByMascotaProvider(mascotaId));

    // Sincroniza los datos del FutureProvider hacia el notifier, preservando
    // filtros y ajustando la página al rango válido (REQ-023). El listener
    // no usa fireImmediately para no mutar estado durante el build.
    ref.listen<AsyncValue<List<Consulta>>>(
      consultasByMascotaProvider(mascotaId),
      (previous, next) {
        next.whenData(
          (consultas) => ref
              .read(historiaClinicaProvider(mascotaId).notifier)
              .updateConsultas(consultas),
        );
      },
    );

    final hc = ref.watch(historiaClinicaProvider(mascotaId));
    final notifier = ref.read(historiaClinicaProvider(mascotaId).notifier);

    // Sin Scaffold propio: la página vive embebida en el Scaffold del detalle
    // de mascota (tab "Historia Clínica"). Evita el AppBar/FAB anidados y
    // conserva el Material necesario para los inputs cuando se usa standalone.
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          consultasAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (consultas) {
              return Column(
                children: [
                  _FiltrosBar(hc: hc, notifier: notifier, mascotaId: mascotaId),
                  _PaginationBar(hc: hc, notifier: notifier),
                  Expanded(
                    child: hc.filteredConsultas.isEmpty
                        ? _EmptyState(
                            hasFilters: hc.hasActiveFilters,
                            onClear: notifier.clearFilters,
                          )
                        : _TimelineList(hc: hc),
                  ),
                ],
              );
            },
          ),
          Builder(
            builder: (context) {
              final puedeGestionar = ref.watch(puedeProvider(Permiso.historiaClinicaCrear));
              if (!puedeGestionar) return const SizedBox.shrink();
              return Positioned(
                right: VeteSpacing.lg,
                bottom: VeteSpacing.lg,
                child: FloatingActionButton(
                  key: const Key('fab_nueva_consulta'),
                  onPressed: () =>
                      context.push('/consultas/nueva', extra: mascotaId),
                  child: const Icon(Icons.add),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FiltrosBar extends StatefulWidget {
  final HistoriaClinicaState hc;
  final HistoriaClinicaNotifier notifier;
  final String mascotaId;

  const _FiltrosBar({
    required this.hc,
    required this.notifier,
    required this.mascotaId,
  });

  @override
  State<_FiltrosBar> createState() => _FiltrosBarState();
}

class _FiltrosBarState extends State<_FiltrosBar> {
  late final TextEditingController _veterinarioController;

  @override
  void initState() {
    super.initState();
    _veterinarioController =
        TextEditingController(text: widget.hc.filtroVeterinario);
  }

  @override
  void didUpdateWidget(covariant _FiltrosBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sincroniza el controller cuando el filtro se limpia por fuera de la
    // barra (ej. botón limpiar del estado vacío).
    if (widget.hc.filtroVeterinario.isEmpty &&
        _veterinarioController.text.isNotEmpty) {
      _veterinarioController.clear();
    }
  }

  @override
  void dispose() {
    _veterinarioController.dispose();
    super.dispose();
  }

  Future<void> _pickFecha({
    required DateTime? actual,
    required void Function(DateTime?) onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: actual ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) onPicked(picked);
  }

  @override
  Widget build(BuildContext context) {
    final hc = widget.hc;
    final notifier = widget.notifier;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        VeteSpacing.lg,
        VeteSpacing.md,
        VeteSpacing.lg,
        0,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<TipoEvento?>(
                  key: const Key('filtro_tipo_evento'),
                  initialValue: hc.filtroTipoEvento,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de evento',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<TipoEvento?>(
                      value: null,
                      child: Text('Todos'),
                    ),
                    ...TipoEvento.values.map(
                      (t) => DropdownMenuItem<TipoEvento?>(
                        value: t,
                        child: Text(t.label),
                      ),
                    ),
                  ],
                  onChanged: (value) => notifier.updateFiltroTipoEvento(value),
                ),
              ),
              const SizedBox(width: VeteSpacing.sm),
              Consumer(
                builder: (context, ref, _) {
                  final puedeExportar = ref.watch(
                    puedeProvider(Permiso.historiaClinicaExportar),
                  );
                  if (!puedeExportar) return const SizedBox.shrink();
                  return _ExportPdfButton(mascotaId: widget.mascotaId);
                },
              ),
              if (hc.hasActiveFilters) ...[
                const SizedBox(width: VeteSpacing.sm),
                IconButton(
                  key: const Key('btn_limpiar_filtros_barra'),
                  tooltip: 'Limpiar filtros',
                  icon: const Icon(Icons.filter_alt_off),
                  onPressed: () {
                    _veterinarioController.clear();
                    notifier.clearFilters();
                  },
                ),
              ],
            ],
          ),
          const SizedBox(height: VeteSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('filtro_veterinario'),
                  controller: _veterinarioController,
                  decoration: const InputDecoration(
                    hintText: 'Filtrar por veterinario',
                    isDense: true,
                    prefixIcon: Icon(Icons.search, size: 20),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: notifier.updateFiltroVeterinario,
                ),
              ),
              const SizedBox(width: VeteSpacing.sm),
              _FechaButton(
                buttonKey: const Key('filtro_fecha_desde'),
                label: 'Desde',
                fecha: hc.fechaDesde,
                onTap: () => _pickFecha(
                  actual: hc.fechaDesde,
                  onPicked: notifier.setFechaDesde,
                ),
              ),
              const SizedBox(width: VeteSpacing.sm),
              _FechaButton(
                buttonKey: const Key('filtro_fecha_hasta'),
                label: 'Hasta',
                fecha: hc.fechaHasta,
                onTap: () => _pickFecha(
                  actual: hc.fechaHasta,
                  onPicked: notifier.setFechaHasta,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Botón de exportación a PDF de la historia clínica visible (REQ-025).
///
/// Genera el PDF con los eventos filtrados del timeline y lo comparte vía
/// `printing`. Ante cualquier falla muestra un snackbar de error sin
/// alterar el estado de la pantalla (filtros, página y datos se conservan).
class _ExportPdfButton extends ConsumerStatefulWidget {
  final String mascotaId;

  const _ExportPdfButton({required this.mascotaId});

  @override
  ConsumerState<_ExportPdfButton> createState() => _ExportPdfButtonState();
}

class _ExportPdfButtonState extends ConsumerState<_ExportPdfButton> {
  bool _exporting = false;

  Future<void> _exportar() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final mascota =
          await ref.read(mascotaByIdProvider(widget.mascotaId).future);
      if (mascota == null) {
        throw StateError('No se encontró la mascota');
      }
      final propietario = await ref
          .read(getPropietarioByIdProvider(mascota.propietarioId).future);

      final hc = ref.read(historiaClinicaProvider(widget.mascotaId));
      final service = ref.read(historiaClinicaPdfServiceProvider);
      final nombresVeterinarios = ref.read(nombresVeterinariosProvider);
      final bytes = await service.buildPdf(
        mascota: mascota,
        propietario: propietario,
        eventos: hc.filteredConsultas,
        nombresVeterinarios: nombresVeterinarios,
      );
      await service.shareOrPrint(
        bytes,
        fileName: service.fileNameFor(mascota),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            key: const Key('snackbar_error_export_pdf'),
            content: Text('Error al exportar el PDF: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('btn_exportar_pdf'),
      tooltip: 'Exportar PDF',
      icon: _exporting
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.picture_as_pdf),
      onPressed: _exportar,
    );
  }
}

class _FechaButton extends StatelessWidget {
  final Key buttonKey;
  final String label;
  final DateTime? fecha;
  final VoidCallback onTap;

  const _FechaButton({
    required this.buttonKey,
    required this.label,
    required this.fecha,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = fecha != null
        ? DateFormat('dd/MM/yyyy').format(fecha!)
        : label;
    return OutlinedButton(
      key: buttonKey,
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: VeteSpacing.sm),
        minimumSize: const Size(0, 44),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            fecha != null ? Icons.event_available : Icons.event,
            size: 16,
          ),
          const SizedBox(width: VeteSpacing.xs),
          Text(
            fecha != null ? text : label,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _TimelineList extends ConsumerWidget {
  final HistoriaClinicaState hc;

  const _TimelineList({required this.hc});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = hc.pageItems;
    final nombresVeterinarios = ref.watch(nombresVeterinariosProvider);
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        VeteSpacing.lg,
        VeteSpacing.lg,
        VeteSpacing.lg,
        VeteSpacing.xxxl + VeteSpacing.xl,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) => TimelineEntryCard(
        consulta: items[i],
        veterinarioNombre:
            resolverNombreVeterinario(items[i], nombresVeterinarios),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ConsultaDetailPage(consultaId: items[i].id),
            ),
          );
        },
      ),
    );
  }
}

class _PaginationBar extends StatelessWidget {
  final HistoriaClinicaState hc;
  final HistoriaClinicaNotifier notifier;

  const _PaginationBar({required this.hc, required this.notifier});

  @override
  Widget build(BuildContext context) {
    if (hc.totalPages <= 1) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: VeteSpacing.lg,
        vertical: VeteSpacing.sm,
      ),
      child: Row(
        children: [
          IconButton(
            key: const Key('btn_pagina_anterior'),
            tooltip: 'Página anterior',
            icon: const Icon(Icons.chevron_left),
            onPressed:
                hc.currentPage > 1 ? notifier.previousPage : null,
          ),
          Expanded(
            child: Center(
              child: Text(
                'Página ${hc.currentPage} de ${hc.totalPages} · '
                '${hc.rangoVisible}',
                key: const Key('text_rango_pagina'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
          IconButton(
            key: const Key('btn_pagina_siguiente'),
            tooltip: 'Página siguiente',
            icon: const Icon(Icons.chevron_right),
            onPressed: hc.currentPage < hc.totalPages
                ? notifier.nextPage
                : null,
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool hasFilters;
  final VoidCallback? onClear;

  const _EmptyState({required this.hasFilters, required this.onClear});

  @override
  Widget build(BuildContext context) {
    // Scrolleable: si el alto disponible es chico (p.ej. embebido en un tab),
    // el contenido se desplaza en lugar de desbordar. Si sobra espacio, queda
    // centrado verticalmente.
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    hasFilters
                        ? Icons.filter_alt_off
                        : Icons.medical_services_outlined,
                    size: 64,
                  ),
                  const SizedBox(height: VeteSpacing.lg),
                  Text(
                    hasFilters
                        ? 'No hay eventos que coincidan con los filtros'
                        : 'No hay consultas registradas',
                    textAlign: TextAlign.center,
                  ),
                  if (hasFilters) ...[
                    const SizedBox(height: VeteSpacing.md),
                    OutlinedButton.icon(
                      key: const Key('btn_limpiar_filtros'),
                      onPressed: onClear,
                      icon: const Icon(Icons.filter_alt_off),
                      label: const Text('Limpiar filtros'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
