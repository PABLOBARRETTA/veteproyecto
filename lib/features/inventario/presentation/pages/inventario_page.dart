import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/ui/permisos_ui.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import '../../application/providers/inventario_provider.dart';
import '../../domain/entities/medicamento.dart';
import '../widgets/ajuste_masivo_precios_dialog.dart';
import '../widgets/medicamento_detalle_sheet.dart';
import '../widgets/medicamento_form_dialog.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

class InventarioPage extends ConsumerStatefulWidget {
  const InventarioPage({super.key});

  @override
  ConsumerState<InventarioPage> createState() => _InventarioPageState();
}

class _InventarioPageState extends ConsumerState<InventarioPage> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  String _query = '';
  String? _ultimoCodigoEscaneado;

  static final NumberFormat _formato = NumberFormat.currency(
    locale: 'es_AR',
    symbol: r'$',
  );

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  String _normalizarCodigo(String? valor) => (valor ?? '').trim();

  bool _coincide(Medicamento medicamento, String query) {
    final q = query.trim().toLowerCase();
    final texto = [
      medicamento.nombre,
      medicamento.codigoBarras,
      medicamento.laboratorio,
      medicamento.presentacion,
    ].whereType<String>().join(' ').toLowerCase();
    return texto.contains(q);
  }

  Future<void> _procesarEscaneo(
    String value,
    List<Medicamento> medicamentos, {
    required bool puedeVerCostos,
    bool forzar = false,
  }) async {
    final codigo = _normalizarCodigo(value);
    if (codigo.isEmpty) return;

    final coincidencias = medicamentos
        .where(
          (m) => m.activo && _normalizarCodigo(m.codigoBarras) == codigo,
        )
        .toList();
    if (coincidencias.length != 1) return;

    final medicamento = coincidencias.first;
    if (!forzar && _ultimoCodigoEscaneado == codigo) return;
    _ultimoCodigoEscaneado = codigo;

    _searchController.value = TextEditingValue(
      text: codigo,
      selection: TextSelection.collapsed(offset: codigo.length),
    );
    setState(() => _query = codigo);
    await _abrirDetalle(medicamento, puedeVerCostos: puedeVerCostos);
    if (mounted) _searchFocusNode.requestFocus();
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

    final puedeVerCostos = ref.read(puedeProvider(Permiso.inventarioVerCostos));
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

  Future<void> _abrirAjusteMasivo() async {
    final puedeAjustar = ref.read(puedeProvider(Permiso.inventarioAjusteMasivo));
    if (!puedeAjustar) {
      mostrarAccionDenegada(context);
      return;
    }

    final medicamentos = await ref.read(medicamentosTodosProvider.future);
    if (!mounted) return;
    final resultado = await showDialog<AjusteMasivoResultado>(
      context: context,
      builder: (context) => AjusteMasivoPreciosDialog(
        medicamentos: medicamentos,
        puedeGuardar: puedeAjustar,
      ),
    );
    if (resultado == null || !mounted) return;

    await ejecutarConPermiso(
      context: context,
      puede: ref.read(puedeProvider(Permiso.inventarioAjusteMasivo)),
      accion: () async {
        try {
          await ref.read(ajustarPreciosPorLaboratorioUseCaseProvider).call(
                laboratorio: resultado.laboratorio,
                ajuste: resultado.ajuste,
              );
          ref.invalidate(medicamentosTodosProvider);
          ref.invalidate(medicamentosActivosProvider);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Precios actualizados para ${resultado.preview.length} medicamentos de ${resultado.laboratorio}',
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
      },
    );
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
    final puedeAjusteMasivo =
        ref.watch(puedeProvider(Permiso.inventarioAjusteMasivo));

    return Scaffold(
      appBar: VeteAppBar(
        title: 'Inventario',
        actions: [
          if (puedeAjusteMasivo)
            TextButton.icon(
              key: const Key('ajuste-masivo-button'),
              onPressed: _abrirAjusteMasivo,
              icon: const Icon(Icons.tune),
              label: const Text('Ajuste masivo'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: medicamentosAsync.when(
              loading: () => TextField(
                key: const Key('inventario-search-field'),
                controller: _searchController,
                focusNode: _searchFocusNode,
                autofocus: true,
                textInputAction: TextInputAction.search,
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
                            setState(() {
                              _query = '';
                              _ultimoCodigoEscaneado = null;
                            });
                            _searchFocusNode.requestFocus();
                          },
                        )
                      : null,
                ),
                onChanged: (value) => setState(() {
                  _query = value.trim();
                  _ultimoCodigoEscaneado = null;
                }),
              ),
              error: (_, __) => TextField(
                key: const Key('inventario-search-field'),
                controller: _searchController,
                focusNode: _searchFocusNode,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre, código o laboratorio...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (value) => setState(() {
                  _query = value.trim();
                  _ultimoCodigoEscaneado = null;
                }),
              ),
              data: (medicamentos) => TextField(
                key: const Key('inventario-search-field'),
                controller: _searchController,
                focusNode: _searchFocusNode,
                autofocus: true,
                textInputAction: TextInputAction.search,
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
                            setState(() {
                              _query = '';
                              _ultimoCodigoEscaneado = null;
                            });
                            _searchFocusNode.requestFocus();
                          },
                        )
                      : null,
                ),
                onChanged: (value) {
                  final limpio = value.trim();
                  setState(() {
                    _query = limpio;
                    _ultimoCodigoEscaneado = null;
                  });
                  _procesarEscaneo(
                    value,
                    medicamentos,
                    puedeVerCostos: puedeVerCostos,
                  );
                },
                onSubmitted: (value) => _procesarEscaneo(
                  value,
                  medicamentos,
                  puedeVerCostos: puedeVerCostos,
                  forzar: true,
                ),
              ),
            ),
          ),
          Expanded(
            child: medicamentosAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) =>
                  Center(child: Text(ErrorFormatter.toUserMessage(error))),
              data: (medicamentos) {
                final filtrados =
                    medicamentos.where((m) => _coincide(m, _query)).toList();
                final stockBajo = medicamentos
                    .where(
                      (m) =>
                          m.activo &&
                          m.stockMinimo > 0 &&
                          m.stock <= m.stockMinimo,
                    )
                    .toList();

                return LayoutBuilder(
                  builder: (context, constraints) {
                    // Pantallas anchas: tabla flexible. Pantallas angostas:
                    // tarjetas apiladas para evitar cortes de texto y scroll
                    // horizontal en equipos chicos.
                    final usarTabla = constraints.maxWidth >= 720;

                    return Column(
                      children: [
                        if (stockBajo.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                            child: VeteCard(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.warning_amber_rounded,
                                        color:
                                            Theme.of(context).colorScheme.error,
                                      ),
                                      const SizedBox(width: 8),
                                      const Expanded(
                                        child: Text('Alertas de stock mínimo'),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final medicamento in stockBajo)
                                        Chip(
                                          key: Key(
                                            'alerta-stock-${medicamento.id}',
                                          ),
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
                        Expanded(
                          child: filtrados.isEmpty
                              ? Center(
                                  child: Text(
                                    _query.isEmpty
                                        ? 'No hay medicamentos registrados'
                                        : 'No hay resultados para la búsqueda',
                                  ),
                                )
                              : Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 12, 16, 0),
                                  child: usarTabla
                                      ? _construirTabla(
                                          filtrados,
                                          puedeEditar: puedeEditar,
                                          puedeDarDeBaja: puedeDarDeBaja,
                                          puedeVerCostos: puedeVerCostos,
                                        )
                                      : _construirTarjetas(
                                          filtrados,
                                          puedeEditar: puedeEditar,
                                          puedeDarDeBaja: puedeDarDeBaja,
                                          puedeVerCostos: puedeVerCostos,
                                        ),
                                ),
                        ),
                      ],
                    );
                  },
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

  Future<void> _abrirDetalle(
    Medicamento medicamento, {
    required bool puedeVerCostos,
  }) {
    return mostrarDetalleMedicamento(
      context,
      medicamento: medicamento,
      puedeVerCostos: puedeVerCostos,
    );
  }

  String _texto(String? valor) {
    final limpio = valor?.trim() ?? '';
    return limpio.isEmpty ? '-' : limpio;
  }

  String _subtitulo(Medicamento medicamento) {
    return [medicamento.laboratorio, medicamento.presentacion]
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .join(' · ');
  }

  Widget _textoAjustado(
    String texto, {
    int? maxLines,
    TextStyle? style,
    TextAlign? textAlign,
  }) {
    return Text(
      texto,
      softWrap: true,
      maxLines: maxLines,
      overflow: maxLines == null ? TextOverflow.visible : TextOverflow.ellipsis,
      style: style,
      textAlign: textAlign,
    );
  }

  List<Widget> _acciones(
    Medicamento medicamento, {
    required bool puedeEditar,
    required bool puedeDarDeBaja,
  }) {
    return [
      if (puedeEditar)
        IconButton(
          key: Key('editar-medicamento-${medicamento.id}'),
          tooltip: 'Editar',
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => _abrirFormulario(medicamento),
        ),
      if (puedeDarDeBaja && medicamento.activo)
        IconButton(
          key: Key('baja-medicamento-${medicamento.id}'),
          tooltip: 'Dar de baja',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _darDeBaja(medicamento),
        ),
      VeteChip(
        label: medicamento.activo ? 'Activo' : 'Inactivo',
        type: medicamento.activo ? ChipType.success : ChipType.error,
      ),
    ];
  }

  Widget _construirTabla(
    List<Medicamento> medicamentos, {
    required bool puedeEditar,
    required bool puedeDarDeBaja,
    required bool puedeVerCostos,
  }) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;
    final estiloEncabezado = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w700,
      color: colors.textSecondary,
    );

    Widget encabezado(String label, int flex) {
      return Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: VeteSpacing.sm,
            vertical: VeteSpacing.md,
          ),
          child: Text(
            label,
            softWrap: true,
            style: estiloEncabezado,
          ),
        ),
      );
    }

    Widget celda(int flex, Widget child) {
      return Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: VeteSpacing.sm,
            vertical: VeteSpacing.md,
          ),
          child: child,
        ),
      );
    }

    return VeteCard(
      key: const Key('inventario-tabla'),
      margin: EdgeInsets.zero,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: theme.colorScheme.surfaceContainerHighest,
              child: Row(
                children: [
                  encabezado('Producto', 4),
                  encabezado('Código', 2),
                  encabezado('Stock', 1),
                  encabezado('Mínimo', 1),
                  encabezado('Vencimiento', 2),
                  if (puedeVerCostos) encabezado('Costo', 2),
                  if (puedeVerCostos) encabezado('Margen', 1),
                  encabezado('Precio', 2),
                  encabezado('Acciones', 4),
                ],
              ),
            ),
            const Divider(height: 1),
            for (var i = 0; i < medicamentos.length; i++) ...[
              InkWell(
                key: ValueKey('fila-${medicamentos[i].id}'),
                onTap: () => _abrirDetalle(
                  medicamentos[i],
                  puedeVerCostos: puedeVerCostos,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    celda(
                      4,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _textoAjustado(
                            medicamentos[i].nombre,
                            maxLines: 2,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (_subtitulo(medicamentos[i]).isNotEmpty) ...[
                            const SizedBox(height: 2),
                            _textoAjustado(
                              _subtitulo(medicamentos[i]),
                              maxLines: 2,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    celda(
                      2,
                      _textoAjustado(
                        medicamentos[i].codigoBarras ?? '-',
                        maxLines: 2,
                      ),
                    ),
                    celda(1, _textoAjustado('${medicamentos[i].stock}')),
                    celda(1, _textoAjustado('${medicamentos[i].stockMinimo}')),
                    celda(
                      2,
                      _textoAjustado(
                        medicamentos[i].fechaVencimiento == null
                            ? '-'
                            : DateFormat('dd/MM/yyyy').format(
                                medicamentos[i].fechaVencimiento!,
                              ),
                        maxLines: 2,
                      ),
                    ),
                    if (puedeVerCostos)
                      celda(
                        2,
                        _textoAjustado(
                          _formato.format(medicamentos[i].costoNeto),
                          maxLines: 2,
                        ),
                      ),
                    if (puedeVerCostos)
                      celda(
                        1,
                        _textoAjustado(
                          '${_margen(medicamentos[i]).toStringAsFixed(1)} %',
                          maxLines: 2,
                        ),
                      ),
                    celda(
                      2,
                      _textoAjustado(
                        _formato.format(medicamentos[i].precio),
                        maxLines: 2,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    celda(
                      4,
                      Wrap(
                        spacing: VeteSpacing.xs,
                        runSpacing: VeteSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: _acciones(
                          medicamentos[i],
                          puedeEditar: puedeEditar,
                          puedeDarDeBaja: puedeDarDeBaja,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (i != medicamentos.length - 1) const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }

  Widget _construirTarjetas(
    List<Medicamento> medicamentos, {
    required bool puedeEditar,
    required bool puedeDarDeBaja,
    required bool puedeVerCostos,
  }) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;

    return ListView.separated(
      key: const Key('inventario-tabla'),
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: medicamentos.length,
      separatorBuilder: (_, __) => const SizedBox(height: VeteSpacing.md),
      itemBuilder: (context, index) {
        final medicamento = medicamentos[index];
        final subtitulo = _subtitulo(medicamento);

        return VeteCard(
          margin: EdgeInsets.zero,
          child: InkWell(
            borderRadius: BorderRadius.circular(VeteRadii.md),
            onTap: () => _abrirDetalle(
              medicamento,
              puedeVerCostos: puedeVerCostos,
            ),
            child: Padding(
              padding: const EdgeInsets.all(VeteSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _textoAjustado(
                          medicamento.nombre,
                          maxLines: 3,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(width: VeteSpacing.sm),
                      VeteChip(
                        label: medicamento.activo ? 'Activo' : 'Inactivo',
                        type: medicamento.activo
                            ? ChipType.success
                            : ChipType.error,
                      ),
                    ],
                  ),
                  if (_texto(medicamento.descripcion) != '-') ...[
                    const SizedBox(height: VeteSpacing.xs),
                    _textoAjustado(
                      medicamento.descripcion!.trim(),
                      maxLines: 3,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                  if (subtitulo.isNotEmpty) ...[
                    const SizedBox(height: VeteSpacing.xs),
                    _textoAjustado(
                      subtitulo,
                      maxLines: 2,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: VeteSpacing.sm),
                  _lineaDato('Código', _texto(medicamento.codigoBarras)),
                  _lineaDato('Stock', '${medicamento.stock}'),
                  _lineaDato('Mínimo', '${medicamento.stockMinimo}'),
                  _lineaDato(
                    'Vencimiento',
                    medicamento.fechaVencimiento == null
                        ? '-'
                        : DateFormat('dd/MM/yyyy')
                            .format(medicamento.fechaVencimiento!),
                  ),
                  if (puedeVerCostos) ...[
                    const Divider(),
                    _lineaDato('Costo', _formato.format(medicamento.costoNeto)),
                    _lineaDato(
                      'Margen',
                      '${_margen(medicamento).toStringAsFixed(1)} %',
                    ),
                  ],
                  const Divider(),
                  _textoAjustado(
                    'Precio: ${_formato.format(medicamento.precio)}',
                    maxLines: 2,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: VeteSpacing.sm),
                  Wrap(
                    spacing: VeteSpacing.sm,
                    runSpacing: VeteSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: _acciones(
                      medicamento,
                      puedeEditar: puedeEditar,
                      puedeDarDeBaja: puedeDarDeBaja,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _lineaDato(String etiqueta, String valor) {
    final theme = Theme.of(context);
    final colors = theme.extension<VeteColors>()!;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: _textoAjustado(
              etiqueta,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: VeteSpacing.sm),
          Expanded(
            child: _textoAjustado(valor, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
