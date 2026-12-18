import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';

/// Modal de selección de mascota con buscador y filtrado dinámico en tiempo
/// real. Devuelve la [Mascota] elegida vía `Navigator.pop`.
class MascotaSelectorSheet extends StatefulWidget {
  final List<Mascota> mascotas;

  const MascotaSelectorSheet({super.key, required this.mascotas});

  @override
  State<MascotaSelectorSheet> createState() => _MascotaSelectorSheetState();
}

class _MascotaSelectorSheetState extends State<MascotaSelectorSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Mascota> get _filtradas {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return widget.mascotas;
    return widget.mascotas.where((m) {
      final propietario = m.propietarioDescripcion?.toLowerCase() ?? '';
      return m.nombre.toLowerCase().contains(query) ||
          propietario.contains(query);
    }).toList();
  }

  String _tituloOpcion(Mascota m) {
    final propietario = m.propietarioDescripcion;
    return propietario == null
        ? m.nombre
        : '${m.nombre} — Dueño: $propietario';
  }

  @override
  Widget build(BuildContext context) {
    final filtradas = _filtradas;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(VeteSpacing.md),
            child: TextFormField(
              key: const Key('mascota_search_input'),
              controller: _searchController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Buscar mascota',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Flexible(
            child: filtradas.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(VeteSpacing.lg),
                    child: Text('No se encontraron mascotas'),
                  )
                : ListView(
                    shrinkWrap: true,
                    children: filtradas
                        .map((m) => ListTile(
                              key: Key('mascota_option_${m.id}'),
                              leading: const Icon(Icons.pets),
                              title: Text(_tituloOpcion(m)),
                              subtitle: Text(m.especie.displayName),
                              onTap: () => Navigator.of(context).pop(m),
                            ))
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }
}
