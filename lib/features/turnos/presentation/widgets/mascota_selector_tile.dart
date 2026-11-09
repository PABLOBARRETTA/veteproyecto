import 'package:flutter/material.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';

/// Tile presentacional que muestra la mascota asociada al turno.
class MascotaSelectorTile extends StatelessWidget {
  final Mascota? mascota;
  final VoidCallback onTap;

  const MascotaSelectorTile({
    super.key,
    required this.mascota,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final m = mascota;
    return ListTile(
      key: const Key('mascota_selector_tile'),
      leading: const Icon(Icons.pets),
      title: Text(m != null ? m.nombre : 'Seleccionar mascota'),
      subtitle: m != null ? Text(m.especie.displayName) : null,
      onTap: onTap,
    );
  }
}
