import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/permisos_ui.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

class VeterinariosPage extends ConsumerStatefulWidget {
  const VeterinariosPage({super.key});

  @override
  ConsumerState<VeterinariosPage> createState() => _VeterinariosPageState();
}

class _VeterinariosPageState extends ConsumerState<VeterinariosPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _coincide(Veterinario veterinario, String query) {
    final texto = [
      veterinario.nombre,
      veterinario.especialidad,
      veterinario.matricula,
      veterinario.email,
      veterinario.telefono,
    ].whereType<String>().join(' ').toLowerCase();
    return texto.contains(query.toLowerCase());
  }

  Future<void> _darDeBaja(Veterinario veterinario) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dar de baja'),
        content: Text(
          '¿Dar de baja a ${veterinario.nombre}? Esta acción es lógica.',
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
      puede: ref.read(puedeProvider(Permiso.veterinariosDarDeBaja)),
      accion: () async {
        try {
          await ref
              .read(deactivateVeterinarioUseCaseProvider)
              .call(veterinario.id);
          invalidateVeterinariosProviders(
            ref.invalidate,
            veterinarioId: veterinario.id,
          );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Veterinario dado de baja'),
              backgroundColor: Colors.green,
            ),
          );
        } catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('No se pudo dar de baja: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final veterinariosAsync = ref.watch(veterinariosListProvider);
    final puedeCrear = ref.watch(puedeProvider(Permiso.veterinariosCrear));
    final puedeEditar = ref.watch(puedeProvider(Permiso.veterinariosEditar));
    final puedeDarDeBaja =
        ref.watch(puedeProvider(Permiso.veterinariosDarDeBaja));

    return Scaffold(
      appBar: const VeteAppBar(title: 'Veterinarios'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              key: const Key('veterinarios-search-field'),
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, matrícula o email...',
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
            child: veterinariosAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text('Error: $error')),
              data: (veterinarios) {
                final filtrados = veterinarios
                    .where((v) => _coincide(v, _query))
                    .toList();
                if (filtrados.isEmpty) {
                  return Center(
                    child: Text(
                      _query.isEmpty
                          ? 'No hay veterinarios registrados'
                          : 'No hay resultados para la búsqueda',
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: filtrados.length,
                  itemBuilder: (context, index) {
                    final veterinario = filtrados[index];
                    final detalles = <String>[
                      if (veterinario.especialidad != null)
                        veterinario.especialidad!,
                      if (veterinario.matricula != null)
                        'Mat. ${veterinario.matricula}',
                      if (veterinario.email != null) veterinario.email!,
                      if (veterinario.telefono != null) veterinario.telefono!,
                    ];
                    return ListTile(
                      key: Key('veterinario-tile-${veterinario.id}'),
                      title: Text(veterinario.nombre),
                      subtitle: Text(detalles.join(' · ')),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          VeteChip(
                            label: veterinario.activo ? 'Activo' : 'Inactivo',
                            type: veterinario.activo
                                ? ChipType.success
                                : ChipType.error,
                          ),
                          if (puedeEditar && veterinario.activo)
                            IconButton(
                              key: Key('editar-${veterinario.id}'),
                              tooltip: 'Editar',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => context.push(
                                '/agenda/veterinarios/${veterinario.id}/editar',
                                extra: veterinario,
                              ),
                            ),
                          if (puedeDarDeBaja && veterinario.activo)
                            IconButton(
                              key: Key('baja-${veterinario.id}'),
                              tooltip: 'Dar de baja',
                              icon: const Icon(Icons.person_off_outlined),
                              onPressed: () => _darDeBaja(veterinario),
                            ),
                        ],
                      ),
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
              key: const Key('nuevo-veterinario-fab'),
              onPressed: () => context.push('/agenda/veterinarios/nuevo'),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
