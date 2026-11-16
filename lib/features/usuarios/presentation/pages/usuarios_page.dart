import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';

class UsuariosPage extends ConsumerStatefulWidget {
  const UsuariosPage({super.key});

  @override
  ConsumerState<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends ConsumerState<UsuariosPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _displayError(Object error) {
    if (error is UsuarioException) return error.message;
    return 'Error: $error';
  }

  Future<void> _darDeBaja(Usuario usuario) async {
    final actual = ref.read(usuarioActualProvider);
    if (actual == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dar de baja'),
        content: Text(
          '¿Dar de baja a ${usuario.nombre}? Esta acción es lógica.',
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

    try {
      await ref.read(darDeBajaUsuarioUseCaseProvider).call(
            id: usuario.id,
            usuarioActualId: actual.id,
          );
      ref.invalidate(usuariosListProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Usuario dado de baja'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_displayError(e)),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuariosAsync = ref.watch(usuariosListProvider(_query));

    return Scaffold(
      appBar: const VeteAppBar(title: 'Usuarios'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              key: const Key('usuarios-search-field'),
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o email...',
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
            child: usuariosAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text('Error: $error')),
              data: (usuarios) {
                if (usuarios.isEmpty) {
                  return Center(
                    child: Text(
                      _query.isEmpty
                          ? 'No hay usuarios registrados'
                          : 'No hay resultados para la búsqueda',
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: usuarios.length,
                  itemBuilder: (context, index) {
                    final usuario = usuarios[index];
                    return ListTile(
                      key: Key('usuario-tile-${usuario.id}'),
                      title: Text(usuario.nombre),
                      subtitle: Text(
                        '${usuario.email} • ${usuario.rol.label}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          VeteChip(
                            label: usuario.activo ? 'Activo' : 'Inactivo',
                            type: usuario.activo
                                ? ChipType.success
                                : ChipType.error,
                          ),
                          IconButton(
                            key: Key('editar-${usuario.id}'),
                            tooltip: 'Editar',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => context.push(
                              '/usuarios/${usuario.id}/editar',
                              extra: usuario,
                            ),
                          ),
                          if (usuario.activo)
                            IconButton(
                              key: Key('baja-${usuario.id}'),
                              tooltip: 'Dar de baja',
                              icon: const Icon(Icons.person_off_outlined),
                              onPressed: () => _darDeBaja(usuario),
                            ),
                        ],
                      ),
                      onTap: () => context.push(
                        '/usuarios/${usuario.id}/editar',
                        extra: usuario,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('nuevo-usuario-fab'),
        onPressed: () => context.push('/usuarios/nuevo'),
        child: const Icon(Icons.add),
      ),
    );
  }
}
