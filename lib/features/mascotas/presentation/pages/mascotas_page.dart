import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/mascotas_query.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

class MascotasPage extends ConsumerStatefulWidget {
  const MascotasPage({super.key});

  @override
  ConsumerState<MascotasPage> createState() => _MascotasPageState();
}

class _MascotasPageState extends ConsumerState<MascotasPage> {
  static const Duration _debounceDuration = Duration(milliseconds: 300);

  final _searchController = TextEditingController();
  Timer? _debounce;
  String _rawSearch = '';
  String _searchQuery = '';
  String? _propietarioId;
  bool _showInactive = false;
  int _page = 1;
  String? _lastExactIdNavigated;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  MascotasQuery _buildQuery({String? search, int? page}) {
    return MascotasQuery(
      search: search ?? _searchQuery,
      propietarioId: _propietarioId,
      showInactive: _showInactive,
      page: page ?? _page,
      pageSize: defaultMascotasPageSize,
    );
  }

  void _onSearchChanged(String value) {
    setState(() => _rawSearch = value);
    _debounce?.cancel();
    _debounce = Timer(_debounceDuration, () {
      if (!mounted) return;
      final trimmed = value.trim();
      final applied =
          trimmed.length >= minMascotaSearchLength ? trimmed : '';
      if (applied != _searchQuery) {
        setState(() {
          _searchQuery = applied;
          _page = 1;
        });
      }
      if (applied.isNotEmpty) {
        _navigateToExactId(applied);
      }
    });
  }

  Future<void> _navigateToExactId(String search) async {
    try {
      final paged = await ref.read(
        mascotasPagedProvider(_buildQuery(search: search, page: 1)).future,
      );
      final match = paged.exactIdMatch;
      if (!mounted || match == null) return;
      if (_lastExactIdNavigated == match.id) return;
      _lastExactIdNavigated = match.id;
      context.push('/mascotas/${match.id}');
    } catch (_) {
      // Una búsqueda por ID no debe romper el listado.
    }
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {
      _rawSearch = '';
      _searchQuery = '';
      _page = 1;
    });
  }

  void _onPropietarioChanged(String? propietarioId) {
    setState(() {
      _propietarioId = propietarioId;
      _page = 1;
    });
  }

  void _clearPropietario() => _onPropietarioChanged(null);

  void _toggleInactive(bool selected) {
    setState(() {
      _showInactive = selected;
      _page = 1;
    });
  }

  void _goToPage(int page) => setState(() => _page = page);

  @override
  Widget build(BuildContext context) {
    final propietarios = ref.watch(propietariosListProvider).valueOrNull ??
        const <Propietario>[];
    final propietariosById = <String, Propietario>{
      for (final propietario in propietarios) propietario.id: propietario,
    };
    final resultAsync = ref.watch(mascotasPagedProvider(_buildQuery()));

    return Scaffold(
      appBar: const VeteAppBar(
        title: 'Mascotas',
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              key: const Key('mascotas-search-field'),
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, ID o propietario...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: _rawSearch.isNotEmpty
                    ? IconButton(
                        tooltip: 'Limpiar búsqueda',
                        icon: const Icon(Icons.clear),
                        onPressed: _clearSearch,
                      )
                    : null,
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DropdownButton<String?>(
                  key: const Key('filtro-propietario'),
                  value: _propietarioId,
                  hint: const Text('Todos los propietarios'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Todos los propietarios'),
                    ),
                    ...propietarios.map(
                      (p) => DropdownMenuItem<String?>(
                        value: p.id,
                        child: Text('${p.nombre} ${p.apellido}'),
                      ),
                    ),
                  ],
                  onChanged: _onPropietarioChanged,
                ),
                FilterChip(
                  key: const Key('toggle-inactivas'),
                  label: const Text('Incluir inactivas'),
                  selected: _showInactive,
                  onSelected: _toggleInactive,
                ),
                if (_propietarioId != null)
                  IconButton(
                    key: const Key('quitar-filtro-propietario'),
                    tooltip: 'Quitar filtro',
                    icon: const Icon(Icons.filter_alt_off),
                    onPressed: _clearPropietario,
                  ),
              ],
            ),
          ),
          Expanded(
            child: resultAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text('Error: $error')),
              data: (result) => Column(
                children: [
                  Expanded(
                    child: result.isEmpty
                        ? Center(child: Text(_emptyMessage()))
                        : ListView.builder(
                            itemCount: result.items.length,
                            itemBuilder: (context, index) {
                              final mascota = result.items[index];
                              return _MascotaTile(
                                mascota: mascota,
                                propietario:
                                    propietariosById[mascota.propietarioId],
                              );
                            },
                          ),
                  ),
                  if (result.isNotEmpty)
                    _PaginationBar(
                      result: result,
                      countLabel: _countLabel(result, propietariosById),
                      onPage: _goToPage,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/mascotas/nueva'),
        child: const Icon(Icons.add),
      ),
    );
  }

  String _emptyMessage() {
    if (_propietarioId != null) {
      return 'No se encontraron mascotas para ese propietario';
    }
    if (_searchQuery.isNotEmpty) {
      return 'No se encontraron mascotas con ese nombre';
    }
    return 'No hay mascotas registradas';
  }

  String _countLabel(
    PagedMascotas result,
    Map<String, Propietario> propietariosById,
  ) {
    if (_propietarioId != null) {
      final propietario = propietariosById[_propietarioId];
      final name = propietario != null
          ? '${propietario.nombre} ${propietario.apellido}'
          : 'propietario seleccionado';
      return 'Mostrando ${result.totalItems} mascotas de $name';
    }

    if (result.totalItems <= result.pageSize) {
      return 'Mostrando ${result.totalItems} de ${result.totalItems}';
    }

    return 'Mostrando ${result.firstItemNumber}-${result.lastItemNumber} '
        'de ${result.totalItems}';
  }
}

class _PaginationBar extends StatelessWidget {
  final PagedMascotas result;
  final String countLabel;
  final ValueChanged<int> onPage;

  const _PaginationBar({
    required this.result,
    required this.countLabel,
    required this.onPage,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(countLabel),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: const Key('pagina-primera'),
                tooltip: 'Primera página',
                icon: const Icon(Icons.first_page),
                onPressed:
                    result.hasPreviousPage ? () => onPage(1) : null,
              ),
              IconButton(
                key: const Key('pagina-anterior'),
                tooltip: 'Página anterior',
                icon: const Icon(Icons.chevron_left),
                onPressed: result.hasPreviousPage
                    ? () => onPage(result.page - 1)
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text('Página ${result.page} de ${result.totalPages}'),
              ),
              IconButton(
                key: const Key('pagina-siguiente'),
                tooltip: 'Página siguiente',
                icon: const Icon(Icons.chevron_right),
                onPressed: result.hasNextPage
                    ? () => onPage(result.page + 1)
                    : null,
              ),
              IconButton(
                key: const Key('pagina-ultima'),
                tooltip: 'Última página',
                icon: const Icon(Icons.last_page),
                onPressed: result.hasNextPage
                    ? () => onPage(result.totalPages)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MascotaTile extends StatelessWidget {
  final Mascota mascota;
  final Propietario? propietario;

  const _MascotaTile({required this.mascota, this.propietario});

  @override
  Widget build(BuildContext context) {
    final ownerName = propietario != null
        ? '${propietario!.nombre} ${propietario!.apellido}'
        : 'Sin propietario';

    final details = [
      mascota.especie.displayName,
      if (mascota.raza != null && mascota.raza!.isNotEmpty) mascota.raza!,
      ownerName,
      if (mascota.ageDescription != null) mascota.ageDescription!,
    ].join(' · ');

    final fotoProvider = _fotoProvider(mascota.foto);

    return ListTile(
      onTap: () => context.push('/mascotas/${mascota.id}'),
      leading: CircleAvatar(
        backgroundImage: fotoProvider,
        child: fotoProvider == null
            ? const Icon(Icons.pets)
            : null,
      ),
      title: Text(mascota.nombre),
      subtitle: Text(details),
      trailing: mascota.estado
          ? null
          : const VeteChip(label: 'Inactiva', type: ChipType.error),
    );
  }

  ImageProvider? _fotoProvider(String? foto) {
    if (foto == null || foto.isEmpty) return null;
    try {
      return MemoryImage(base64Decode(foto));
    } catch (_) {
      return null;
    }
  }
}
