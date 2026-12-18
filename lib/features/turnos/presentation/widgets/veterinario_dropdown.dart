import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';

/// Dropdown contenedor: lee [veterinariosActivosDesdeUsuariosProvider]
/// (usuarios con rol Veterinario mapeados a su perfil) y notifica la selección.
class VeterinarioDropdown extends ConsumerWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool permitirSinPreferencia;

  const VeterinarioDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.permitirSinPreferencia = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final veterinariosAsync =
        ref.watch(veterinariosActivosDesdeUsuariosProvider);
    return veterinariosAsync.when(
      loading: () => const SizedBox(
        height: 48,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Text(
        'Error al cargar veterinarios: $error',
        style: const TextStyle(color: Colors.red),
      ),
      data: (veterinarios) => DropdownButtonFormField<String?>(
        key: const Key('veterinario_dropdown'),
        initialValue: value,
        decoration: const InputDecoration(
          labelText: 'Veterinario',
          border: OutlineInputBorder(),
        ),
        items: [
          if (permitirSinPreferencia)
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('Sin preferencia'),
            ),
          ...veterinarios.map(
            (v) => DropdownMenuItem<String?>(value: v.id, child: Text(v.nombre)),
          ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}
