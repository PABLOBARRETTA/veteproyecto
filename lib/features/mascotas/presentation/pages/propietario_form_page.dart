import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/core/ui/tokens/vete_spacing.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

class PropietarioFormPage extends ConsumerStatefulWidget {
  final String? propietarioId;

  const PropietarioFormPage({super.key, this.propietarioId});

  @override
  ConsumerState<PropietarioFormPage> createState() => _PropietarioFormPageState();
}

class _PropietarioFormPageState extends ConsumerState<PropietarioFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _apellidoController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _emailController = TextEditingController();
  final _dniController = TextEditingController();
  final _direccionController = TextEditingController();
  bool _guardando = false;

  @override
  void dispose() {
    _nombreController.dispose();
    _apellidoController.dispose();
    _telefonoController.dispose();
    _emailController.dispose();
    _dniController.dispose();
    _direccionController.dispose();
    super.dispose();
  }

  String? _validateDni(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Campo opcional
    }

    final regex = RegExp(r'^\d{7,8}$');
    if (!regex.hasMatch(value)) {
      return 'DNI debe contener solo números (7 u 8 dígitos)';
    }

    return null;
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _guardando = true);

    final propietario = Propietario(
      id: Uuid().v4(),
      nombre: _nombreController.text.trim(),
      apellido: _apellidoController.text.trim(),
      telefono: _telefonoController.text.trim(),
      email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
      dni: _dniController.text.isEmpty ? null : _dniController.text,
      direccion: _direccionController.text.isEmpty ? null : _direccionController.text,
      fechaAlta: DateTime.now(),
    );

    await ref.read(createPropietarioUseCaseProvider).call(propietario);
    ref.invalidate(propietariosListProvider);

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const VeteAppBar(
        title: 'Nuevo Propietario',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nombreController,
                decoration: const InputDecoration(
                  labelText: 'Nombre *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'El nombre es obligatorio' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _apellidoController,
                decoration: const InputDecoration(
                  labelText: 'Apellido *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'El apellido es obligatorio' : null,
              ),
              SizedBox(height: VeteSpacing.lg),
              TextFormField(
                controller: _dniController,
                decoration: InputDecoration(
                  labelText: 'DNI',
                  hintText: 'Ej: 12345678',
                  border: const OutlineInputBorder(),
                  //prefixIcon: Icon(Icons.badge, color: VeteColors.accent),
                  prefixIcon: Icon(Icons.badge, 
                  color: Theme.of(context).extension<VeteColors>()!.accent),
                ),
                keyboardType: TextInputType.number,
                maxLength: 8,
                validator: _validateDni,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _telefonoController,
                decoration: const InputDecoration(
                  labelText: 'Teléfono *',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'El teléfono es obligatorio' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email (opcional)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              SizedBox(height: VeteSpacing.lg),
              TextFormField(
                controller: _direccionController,
                decoration: InputDecoration(
                  labelText: 'Dirección',
                  hintText: 'Calle, número, piso, depto',
                  border: const OutlineInputBorder(),
                  //prefixIcon: Icon(Icons.home, color: VeteColors.accent),
                  prefixIcon: Icon(Icons.home, 
                  color: Theme.of(context).extension<VeteColors>()!.accent),
                  alignLabelWithHint: true,
                ),
                keyboardType: TextInputType.streetAddress,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _guardando ? null : _guardar,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _guardando
                    ? const CircularProgressIndicator()
                    : const Text('Guardar Propietario'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}