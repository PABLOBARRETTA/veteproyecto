import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/usecases/propietarios_query.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

class PropietariosPage extends ConsumerStatefulWidget {
  const PropietariosPage({super.key});

  @override
  ConsumerState<PropietariosPage> createState() => _PropietariosPageState();
}

class _PropietariosPageState extends ConsumerState<PropietariosPage> {
  static const Duration _debounceDuration = Duration(milliseconds: 300);

  final _searchController = TextEditingController();
  Timer? _debounce;
  String _rawSearch = '';
  String _searchQuery = '';
  bool _showInactive = false;
  int _page = 1;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  PropietariosQuery _buildQuery({String? search, int? page}) {
    return PropietariosQuery(
      search: search ?? _searchQuery,
      showInactive: _showInactive,
      page: page ?? _page,
      pageSize: defaultPropietariosPageSize,
    );
  }

  void _onSearchChanged(String value) {
    setState(() => _rawSearch = value);
    _debounce?.cancel();
    _debounce = Timer(_debounceDuration, () {
      if (!mounted) return;
      final trimmed = value.trim();
      final applied =
          trimmed.length >= minPropietarioSearchLength ? trimmed : '';
      if (applied != _searchQuery) {
        setState(() {
          _searchQuery = applied;
          _page = 1;
        });
      }
    });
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

  void _toggleInactive(bool selected) {
    setState(() {
      _showInactive = selected;
      _page = 1;
    });
  }

  void _goToPage(int page) => setState(() => _page = page);

  @override
  Widget build(BuildContext context) {
    final resultAsync = ref.watch(propietariosPagedProvider(_buildQuery()));

    return Scaffold(
      appBar: const VeteAppBar(
        title: 'Propietarios',
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              key: const Key('propietarios-search-field'),
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, apellido o DNI...',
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
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                key: const Key('toggle-inactivos'),
                label: const Text('Incluir inactivos'),
                selected: _showInactive,
                onSelected: _toggleInactive,
              ),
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
                        ? const Center(
                            child: Text('No hay propietarios registrados'),
                          )
                        : ListView.builder(
                            itemCount: result.items.length,
                            itemBuilder: (context, index) => _PropietarioTile(
                              propietario: result.items[index],
                            ),
                          ),
                  ),
                  if (result.isNotEmpty)
                    _PaginationBar(
                      result: result,
                      countLabel: _countLabel(result),
                      onPage: _goToPage,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/propietarios/nuevo'),
        child: const Icon(Icons.add),
      ),
    );
  }

  String _countLabel(PagedPropietarios result) {
    if (result.totalItems <= result.pageSize) {
      return 'Mostrando ${result.totalItems} de ${result.totalItems}';
    }

    return 'Mostrando ${result.firstItemNumber}-${result.lastItemNumber} '
        'de ${result.totalItems}';
  }
}

class _PaginationBar extends StatelessWidget {
  final PagedPropietarios result;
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

class _PropietarioTile extends StatelessWidget {
  final Propietario propietario;

  const _PropietarioTile({required this.propietario});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () => context.push('/propietarios/${propietario.id}'),
      leading: CircleAvatar(child: Text(propietario.nombre[0].toUpperCase())),
      title: Text('${propietario.nombre} ${propietario.apellido}'),
      subtitle: Text(propietario.telefono),
      trailing: propietario.estado
          ? null
          : const VeteChip(label: 'Inactivo', type: ChipType.error),
    );
  }
}
