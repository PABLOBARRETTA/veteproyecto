import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/tokens/vete_spacing.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';

/// Pantalla mostrada cuando el rol no tiene permiso para la ruta (REQ-064).
class SinPermisosPage extends StatelessWidget {
  const SinPermisosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const VeteAppBar(title: 'Acceso restringido'),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(VeteSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 64),
              const SizedBox(height: VeteSpacing.lg),
              const Text(
                'No tenés permisos para acceder a esta sección',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: VeteSpacing.lg),
              ElevatedButton(
                onPressed: () => context.go('/mascotas'),
                child: const Text('Ir al inicio'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
