import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/presentation/pages/propietario_form_page.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

class PropietariosPage extends ConsumerStatefulWidget {
  const PropietariosPage({super.key});

  @override
  ConsumerState<PropietariosPage> createState() => _PropietariosPageState();
}

class _PropietariosPageState extends ConsumerState<PropietariosPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final propietariosAsync = ref.watch(propietariosListProvider);

    return Scaffold(
      appBar: const VeteAppBar(
        title: 'Propietarios',
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          Expanded(
            child: propietariosAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (propietarios) {
                final filtrados = _searchQuery.isEmpty
                    ? propietarios
                    : propietarios
                        .where((p) =>
                            p.nombre.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                            p.apellido.toLowerCase().contains(_searchQuery.toLowerCase()))
                        .toList();

                return filtrados.isEmpty
                    ? const Center(child: Text('No hay propietarios registrados'))
                    : ListView.builder(
                        itemCount: filtrados.length,
                        itemBuilder: (context, index) =>
                            _PropietarioTile(propietario: filtrados[index]),
                      );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PropietarioFormPage()),
        ).then((_) => ref.invalidate(propietariosListProvider)),
        child: const Icon(Icons.add),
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
      leading: CircleAvatar(child: Text(propietario.nombre[0].toUpperCase())),
      title: Text('${propietario.nombre} ${propietario.apellido}'),
      subtitle: Text(propietario.telefono),
      trailing: propietario.email != null
          ? Text(propietario.email!, style: const TextStyle(fontSize: 12))
          : null,
    );
  }
}