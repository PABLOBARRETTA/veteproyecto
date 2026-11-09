import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';

/// Dropdown contenedor: lee [veterinariosActivosProvider] y notifica la selección.
class VeterinarioDropdown extends ConsumerWidget {
  final String? value;
  final ValueChanged<String?> onChanged;

  const VeterinarioDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final veterinariosAsync = ref.watch(veterinariosActivosProvider);
    return veterinariosAsync.when(
      loading: () => const SizedBox(
        height: 48,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Text(
        'Error al cargar veterinarios: $error',
        style: const TextStyle(color: Colors.red),
      ),
      data: (veterinarios) => DropdownButtonFormField<String>(
        key: const Key('veterinario_dropdown'),
        initialValue: value,
        decoration: const InputDecoration(
          labelText: 'Veterinario',
          border: OutlineInputBorder(),
        ),
        items: veterinarios
            .map((v) => DropdownMenuItem(value: v.id, child: Text(v.nombre)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}
