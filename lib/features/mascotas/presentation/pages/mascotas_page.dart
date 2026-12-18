import 'dart:async';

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
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            isDesktop ? 28 : 16,
            isDesktop ? 24 : 16,
            isDesktop ? 28 : 16,
            16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MascotasHeader(
                onCreate: () => context.push('/mascotas/nueva'),
              ),
              const SizedBox(height: 20),
              _MascotasToolbar(
                searchController: _searchController,
                rawSearch: _rawSearch,
                propietarioId: _propietarioId,
                propietarios: propietarios,
                showInactive: _showInactive,
                onSearchChanged: _onSearchChanged,
                onClearSearch: _clearSearch,
                onPropietarioChanged: _onPropietarioChanged,
                onClearPropietario: _clearPropietario,
                onToggleInactive: _toggleInactive,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: resultAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, _) => Center(child: Text('Error: $error')),
                  data: (result) => Column(
                    children: [
                      Expanded(
                        child: result.isEmpty
                            ? _EmptyMascotasState(message: _emptyMessage())
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  final width = constraints.maxWidth;
                                  final crossAxisCount = width >= 1200
                                      ? 3
                                      : width >= 760
                                          ? 2
                                          : 1;
                                  if (crossAxisCount == 1) {
                                    return ListView.separated(
                                      itemCount: result.items.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 12),
                                      itemBuilder: (context, index) {
                                        final mascota = result.items[index];
                                        return _MascotaCard(
                                          mascota: mascota,
                                          propietario:
                                              propietariosById[mascota.propietarioId],
                                        );
                                      },
                                    );
                                  }
                                  return GridView.builder(
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: crossAxisCount,
                                      crossAxisSpacing: 16,
                                      mainAxisSpacing: 16,
                                      mainAxisExtent: 246,
                                    ),
                                    itemCount: result.items.length,
                                    itemBuilder: (context, index) {
                                      final mascota = result.items[index];
                                      return _MascotaCard(
                                        mascota: mascota,
                                        propietario:
                                            propietariosById[mascota.propietarioId],
                                      );
                                    },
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
        ),
      ),
      floatingActionButton: isDesktop
          ? null
          : FloatingActionButton(
              onPressed: () => context.push('/mascotas/nueva'),
              child: const Icon(Icons.add),
            ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    );
  }

  String _emptyMessage() {
    if (_propietarioId != null) {
      return 'No se encontraron mascotas para ese cliente';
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
          : 'cliente seleccionado';
      return 'Mostrando ${result.totalItems} mascotas de $name';
    }

    if (result.totalItems <= result.pageSize) {
      return 'Mostrando ${result.totalItems} de ${result.totalItems}';
    }

    return 'Mostrando ${result.firstItemNumber}-${result.lastItemNumber} '
        'de ${result.totalItems}';
  }
}

class _MascotasHeader extends StatelessWidget {
  final VoidCallback onCreate;

  const _MascotasHeader({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mascotas',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0A2540),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Administrá pacientes, clientes y fichas en un solo lugar.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: const Color(0xFF64748B),
          ),
        ),
      ],
    );

    final button = ElevatedButton.icon(
      key: const Key('nueva-mascota-btn'),
      onPressed: onCreate,
      icon: const Icon(Icons.add),
      label: const Text('Nueva Mascota'),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF00B4D8),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    if (!isDesktop) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: button),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: title),
        const SizedBox(width: 16),
        button,
      ],
    );
  }
}

class _MascotasToolbar extends StatelessWidget {
  final TextEditingController searchController;
  final String rawSearch;
  final String? propietarioId;
  final List<Propietario> propietarios;
  final bool showInactive;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String?> onPropietarioChanged;
  final VoidCallback onClearPropietario;
  final ValueChanged<bool> onToggleInactive;

  const _MascotasToolbar({
    required this.searchController,
    required this.rawSearch,
    required this.propietarioId,
    required this.propietarios,
    required this.showInactive,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onPropietarioChanged,
    required this.onClearPropietario,
    required this.onToggleInactive,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0A2540),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 980;
          final searchField = TextField(
            key: const Key('mascotas-search-field'),
            controller: searchController,
            decoration: InputDecoration(
              hintText: 'Buscar por nombre, ID o cliente...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              suffixIcon: rawSearch.isNotEmpty
                  ? IconButton(
                      tooltip: 'Limpiar búsqueda',
                      icon: const Icon(Icons.clear),
                      onPressed: onClearSearch,
                    )
                  : null,
            ),
            onChanged: onSearchChanged,
          );

          final ownerFilter = Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                key: const Key('filtro-propietario'),
                value: propietarioId,
                hint: const Text('Todos los clientes'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Todos los clientes'),
                  ),
                  ...propietarios.map(
                    (p) => DropdownMenuItem<String?>(
                      value: p.id,
                      child: Text('${p.nombre} ${p.apellido}'),
                    ),
                  ),
                ],
                onChanged: onPropietarioChanged,
              ),
            ),
          );

          final controls = Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ownerFilter,
              FilterChip(
                key: const Key('toggle-inactivas'),
                label: const Text('Incluir inactivas'),
                selected: showInactive,
                onSelected: onToggleInactive,
                selectedColor: const Color(0xFFE6F8FC),
                checkmarkColor: const Color(0xFF00B4D8),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              if (propietarioId != null)
                IconButton(
                  key: const Key('quitar-filtro-propietario'),
                  tooltip: 'Quitar filtro',
                  icon: const Icon(Icons.filter_alt_off),
                  onPressed: onClearPropietario,
                ),
            ],
          );

          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: searchField),
                const SizedBox(width: 16),
                Expanded(flex: 6, child: controls),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              searchField,
              const SizedBox(height: 12),
              controls,
            ],
          );
        },
      ),
    );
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
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(
              countLabel,
              style: const TextStyle(
                color: Color(0xFF475569),
                fontWeight: FontWeight.w500,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: const Key('pagina-primera'),
                  tooltip: 'Primera página',
                  icon: const Icon(Icons.first_page),
                  onPressed: result.hasPreviousPage ? () => onPage(1) : null,
                ),
                IconButton(
                  key: const Key('pagina-anterior'),
                  tooltip: 'Página anterior',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: result.hasPreviousPage
                      ? () => onPage(result.page - 1)
                      : null,
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Página ${result.page} de ${result.totalPages}',
                    style: const TextStyle(
                      color: Color(0xFF0A2540),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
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
      ),
    );
  }
}
class _MascotaCard extends StatelessWidget {
  final Mascota mascota;
  final Propietario? propietario;

  const _MascotaCard({required this.mascota, this.propietario});

  @override
  Widget build(BuildContext context) {
    final ownerName = propietario != null
        ? '${propietario!.nombre} ${propietario!.apellido}'
        : 'Sin cliente';
    final fotoProvider = _fotoProvider(mascota.foto);
    final subtitle = [
      if (mascota.raza != null && mascota.raza!.isNotEmpty) mascota.raza!,
      if (mascota.ageDescription != null) mascota.ageDescription!,
    ].join(' · ');

    return Material(
      color: Colors.white,
      elevation: 0,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/mascotas/${mascota.id}'),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE6EDF5)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0C0A2540),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: const Color(0xFFE6F8FC),
                    foregroundColor: const Color(0xFF00B4D8),
                    backgroundImage: fotoProvider,
                    child: fotoProvider == null
                        ? Icon(_speciesIcon(mascota.especie), size: 28)
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                mascota.nombre,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0A2540),
                                ),
                              ),
                            ),
                            if (!mascota.estado)
                              const VeteChip(
                                label: 'Inactiva',
                                type: ChipType.error,
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _SpeciesBadge(especie: mascota.especie),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              if (subtitle.isNotEmpty) const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.person_outline, size: 18, color: Color(0xFF64748B)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ownerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF334155),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 20, color: Color(0xFFEDF2F7)),
              Row(
                children: [
                  TextButton.icon(
                    key: Key('ver-mascota-${mascota.id}'),
                    onPressed: () => context.push('/mascotas/${mascota.id}'),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Ver ficha'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF00B4D8),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  IconButton(
                    key: Key('editar-mascota-${mascota.id}'),
                    tooltip: 'Editar',
                    onPressed: () => context.push('/mascotas/${mascota.id}/editar'),
                    icon: const Icon(Icons.edit_outlined),
                    color: const Color(0xFF0A2540),
                  ),
                  IconButton(
                    key: Key('abrir-mascota-${mascota.id}'),
                    tooltip: 'Abrir',
                    onPressed: () => context.push('/mascotas/${mascota.id}'),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    color: const Color(0xFF00B4D8),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  ImageProvider? _fotoProvider(String? foto) {
    if (foto == null || !foto.startsWith('http')) return null;
    return NetworkImage(foto);
  }

  IconData _speciesIcon(Especie especie) {
    switch (especie) {
      case Especie.perro:
        return Icons.pets;
      case Especie.gato:
        return Icons.pets;
      case Especie.ave:
        return Icons.flutter_dash;
      case Especie.roedor:
        return Icons.cruelty_free;
      case Especie.reptil:
        return Icons.auto_awesome;
      case Especie.otro:
        return Icons.pets;
    }
  }
}

class _SpeciesBadge extends StatelessWidget {
  final Especie especie;

  const _SpeciesBadge({required this.especie});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F8FC),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFBEEAF4)),
      ),
      child: Text(
        especie.displayName,
        style: const TextStyle(
          color: Color(0xFF008CA8),
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyMascotasState extends StatelessWidget {
  final String message;

  const _EmptyMascotasState({required this.message});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 420),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE6F8FC),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.pets, color: Color(0xFF00B4D8), size: 30),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF0A2540),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Probá ajustar la búsqueda o creá una nueva ficha.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}


