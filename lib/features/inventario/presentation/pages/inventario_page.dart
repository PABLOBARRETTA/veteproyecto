import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/ui/permisos_ui.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/inventario/application/providers/inventario_provider.dart';
import 'package:veteproyecto/features/inventario/domain/entities/medicamento.dart';
import 'package:veteproyecto/features/inventario/presentation/widgets/medicamento_form_dialog.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

class InventarioPage extends ConsumerStatefulWidget {
  const InventarioPage({super.key});

  @override
  ConsumerState<InventarioPage> createState() => _InventarioPageState();
}

class _InventarioPageState extends ConsumerState<InventarioPage> {
  final _searchController = TextEditingController();
  String _query = '';

  static final NumberFormat _formato = NumberFormat.currency(
    locale: 'es_AR',
    symbol: r'$',
  );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _coincide(Medicamento medicamento, String query) {
    final texto = [
      medicamento.nombre,
      medicamento.codigoBarras,
      medicamento.laboratorio,
      medicamento.presentacion,
    ].whereType<String>().join(' ').toLowerCase();
    return texto.contains(query.toLowerCase());
  }

  double _margen(Medicamento medicamento) {
    if (medicamento.costoNeto <= 0) return 0;
    return ((medicamento.precio - medicamento.costoNeto) /
        medicamento.costoNeto) *
        100;
  }

  Future<void> _abrirFormulario(Medicamento? medicamento) async {
    final puedeGuardar = ref.read(
      puedeProvider(
        medicamento == null
            ? Permiso.inventarioCrear
            : Permiso.inventarioEditar,
      ),
    );
    if (!puedeGuardar) {
      mostrarAccionDenegada(context);
      return;
    }

    final puedeVerCostos =
        ref.read(puedeProvider(Permiso.inventarioVerCostos));
    final resultado = await showDialog<Medicamento>(
      context: context,
      builder: (context) => MedicamentoFormDialog(
        medicamento: medicamento,
        puedeVerCostos: puedeVerCostos,
        puedeGuardar: puedeGuardar,
      ),
    );
    if (resultado == null || !mounted) return;

    try {
      final repository = ref.read(medicamentosRepositoryProvider);
      if (medicamento == null) {
        await repository.create(resultado);
      } else {
        await repository.update(resultado);
      }
      ref.invalidate(medicamentosTodosProvider);
      ref.invalidate(medicamentosActivosProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            medicamento == null
                ? 'Medicamento creado'
                : 'Medicamento actualizado',
          ),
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
    }
  }

  Future<void> _darDeBaja(Medicamento medicamento) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dar de baja'),
        content: Text(
          '¿Dar de baja a ${medicamento.nombre}? Esta acción es lógica.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await ejecutarConPermiso(
      context: context,
      puede: ref.read(puedeProvider(Permiso.inventarioDarDeBaja)),
      accion: () async {
        try {
          await ref
              .read(medicamentosRepositoryProvider)
              .darDeBaja(medicamento.id);
          ref.invalidate(medicamentosTodosProvider);
          ref.invalidate(medicamentosActivosProvider);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Medicamento dado de baja'),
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
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final medicamentosAsync = ref.watch(medicamentosTodosProvider);
    final puedeCrear = ref.watch(puedeProvider(Permiso.inventarioCrear));
    final puedeEditar = ref.watch(puedeProvider(Permiso.inventarioEditar));
    final puedeDarDeBaja =
        ref.watch(puedeProvider(Permiso.inventarioDarDeBaja));
    final puedeVerCostos =
        ref.watch(puedeProvider(Permiso.inventarioVerCostos));

    return Scaffold(
      appBar: const VeteAppBar(title: 'Inventario'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              key: const Key('inventario-search-field'),
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, código o laboratorio...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        tooltip: 'Limpiar búsqueda',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
              onChanged: (value) => setState(() => _query = value.trim()),
            ),
          ),
          Expanded(
            child: medicamentosAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) =>
                  Center(child: Text(ErrorFormatter.toUserMessage(error))),
              data: (medicamentos) {
                final filtrados = medicamentos
                    .where((m) => _coincide(m, _query))
                    .toList();
                final stockBajo = medicamentos
                    .where(
                      (m) => m.activo && m.stockMinimo > 0 && m.stock <= m.stockMinimo,
                    )
                    .toList();

                return Column(
                  children: [
                    if (stockBajo.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: VeteCard(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text('Alertas de stock mínimo'),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final medicamento in stockBajo)
                                    Chip(
                                      key: Key('alerta-stock-${medicamento.id}'),
                                      label: Text(
                                        '${medicamento.nombre}: ${medicamento.stock} / ${medicamento.stockMinimo}',
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (filtrados.isEmpty)
                      Expanded(
                        child: Center(
                          child: Text(
                            _query.isEmpty
                                ? 'No hay medicamentos registrados'
                                : 'No hay resultados para la búsqueda',
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SingleChildScrollView(
                            child: DataTable(
                              key: const Key('inventario-tabla'),
                              columns: [
                                const DataColumn(label: Text('Producto')),
                                const DataColumn(label: Text('Código')),
                                const DataColumn(label: Text('Stock')),
                                const DataColumn(label: Text('Mínimo')),
                                const DataColumn(label: Text('Vencimiento')),
                                if (puedeVerCostos)
                                  const DataColumn(label: Text('Costo')),
                                if (puedeVerCostos)
                                  const DataColumn(label: Text('Margen')),
                                const DataColumn(label: Text('Precio')),
                                const DataColumn(label: Text('Acciones')),
                              ],
                              rows: [
                                for (final medicamento in filtrados)
                                  DataRow(
                                    key: ValueKey('fila-${medicamento.id}'),
                                    cells: [
                                      DataCell(
                                        SizedBox(
                                          width: 160,
                                          child: Text(
                                            medicamento.nombre,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                      DataCell(
                                        Text(medicamento.codigoBarras ?? '-'),
                                      ),
                                      DataCell(
                                        Text('${medicamento.stock}'),
                                      ),
                                      DataCell(
                                        Text('${medicamento.stockMinimo}'),
                                      ),
                                      DataCell(
                                        Text(
                                          medicamento.fechaVencimiento == null
                                              ? '-'
                                              : DateFormat('dd/MM/yyyy').format(
                                                  medicamento.fechaVencimiento!,
                                                ),
                                        ),
                                      ),
                                      if (puedeVerCostos)
                                        DataCell(
                                          Text(_formato.format(
                                            medicamento.costoNeto,
                                          )),
                                        ),
                                      if (puedeVerCostos)
                                        DataCell(
                                          Text(
                                            '${_margen(medicamento).toStringAsFixed(1)} %',
                                          ),
                                        ),
                                      DataCell(
                                        Text(_formato.format(medicamento.precio)),
                                      ),
                                      DataCell(
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (puedeEditar)
                                              IconButton(
                                                key: Key(
                                                  'editar-medicamento-${medicamento.id}',
                                                ),
                                                tooltip: 'Editar',
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                ),
                                                onPressed: () =>
                                                    _abrirFormulario(medicamento),
                                              ),
                                            if (puedeDarDeBaja && medicamento.activo)
                                              IconButton(
                                                key: Key(
                                                  'baja-medicamento-${medicamento.id}',
                                                ),
                                                tooltip: 'Dar de baja',
                                                icon: const Icon(
                                                  Icons.delete_outline,
                                                ),
                                                onPressed: () =>
                                                    _darDeBaja(medicamento),
                                              ),
                                            VeteChip(
                                              label: medicamento.activo
                                                  ? 'Activo'
                                                  : 'Inactivo',
                                              type: medicamento.activo
                                                  ? ChipType.success
                                                  : ChipType.error,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: puedeCrear
          ? FloatingActionButton(
              key: const Key('nuevo-medicamento-fab'),
              tooltip: 'Nuevo medicamento',
              onPressed: () => _abrirFormulario(null),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
