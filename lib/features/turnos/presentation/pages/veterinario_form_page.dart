import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/ui/tokens/vete_spacing.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/domain/usecases/veterinario_validator.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';

class VeterinarioFormPage extends ConsumerStatefulWidget {
  final String? veterinarioId;
  final Veterinario? initialVeterinario;

  const VeterinarioFormPage({
    super.key,
    this.veterinarioId,
    this.initialVeterinario,
  });

  bool get isEdit => veterinarioId != null;

  @override
  ConsumerState<VeterinarioFormPage> createState() =>
      _VeterinarioFormPageState();
}

class _VeterinarioFormPageState extends ConsumerState<VeterinarioFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _especialidadController = TextEditingController();
  final _matriculaController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _emailController = TextEditingController();
  String? _usuarioId;

  bool _guardando = false;
  bool _cargando = false;
  String? _errorCarga;

  @override
  void initState() {
    super.initState();
    if (widget.initialVeterinario != null) {
      _applyVeterinario(widget.initialVeterinario!);
    } else if (widget.isEdit) {
      _cargando = true;
      _cargar();
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _especialidadController.dispose();
    _matriculaController.dispose();
    _telefonoController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _applyVeterinario(Veterinario veterinario) {
    _nombreController.text = veterinario.nombre;
    _especialidadController.text = veterinario.especialidad ?? '';
    _matriculaController.text = veterinario.matricula ?? '';
    _telefonoController.text = veterinario.telefono ?? '';
    _emailController.text = veterinario.email ?? '';
    _usuarioId = veterinario.usuarioId;
  }

  Future<void> _cargar() async {
    try {
      final veterinario = await ref
          .read(veterinariosRepositoryProvider)
          .getById(widget.veterinarioId!);
      if (!mounted) return;
      if (veterinario == null) {
        setState(() {
          _errorCarga = 'Veterinario no encontrado';
          _cargando = false;
        });
        return;
      }
      setState(() {
        _applyVeterinario(veterinario);
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorCarga = ErrorFormatter.toUserMessage(e);
        _cargando = false;
      });
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _guardando = true);
    try {
      final datos = (
        nombre: _nombreController.text,
        especialidad: _especialidadController.text,
        matricula: _matriculaController.text,
        telefono: _telefonoController.text,
        email: _emailController.text,
        usuarioId: _usuarioId,
      );

      if (widget.isEdit) {
        await ref.read(updateVeterinarioUseCaseProvider).call(
              id: widget.veterinarioId!,
              nombre: datos.nombre,
              especialidad: datos.especialidad,
              matricula: datos.matricula,
              telefono: datos.telefono,
              email: datos.email,
              usuarioId: datos.usuarioId,
            );
      } else {
        await ref.read(createVeterinarioUseCaseProvider).call(
              nombre: datos.nombre,
              especialidad: datos.especialidad,
              matricula: datos.matricula,
              telefono: datos.telefono,
              email: datos.email,
              usuarioId: datos.usuarioId,
            );
      }

      invalidateVeterinariosProviders(
        ref.invalidate,
        veterinarioId: widget.veterinarioId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEdit
                ? 'Veterinario actualizado'
                : 'Veterinario creado',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorFormatter.toUserMessage(e)),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  String? _validarNombre(String? valor) {
    try {
      VeterinarioValidator.validateNombre(valor);
      return null;
    } on VeterinarioValidationException catch (e) {
      return e.message;
    }
  }

  String? _validarEmail(String? valor) {
    try {
      VeterinarioValidator.validateEmail(valor);
      return null;
    } on VeterinarioValidationException catch (e) {
      return e.message;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(
        appBar: VeteAppBar(title: 'Editar veterinario'),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_errorCarga != null) {
      return Scaffold(
        appBar: const VeteAppBar(title: 'Editar veterinario'),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(_errorCarga!),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Volver'),
              ),
            ],
          ),
        ),
      );
    }

    final usuariosAsync = ref.watch(usuariosListProvider(null));

    return Scaffold(
      appBar: VeteAppBar(
        title: widget.isEdit ? 'Editar veterinario' : 'Nuevo veterinario',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(VeteSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('veterinario-nombre'),
                controller: _nombreController,
                decoration: const InputDecoration(
                  labelText: 'Nombre *',
                  border: OutlineInputBorder(),
                ),
                validator: _validarNombre,
              ),
              const SizedBox(height: VeteSpacing.md),
              TextFormField(
                key: const Key('veterinario-especialidad'),
                controller: _especialidadController,
                decoration: const InputDecoration(
                  labelText: 'Especialidad',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: VeteSpacing.md),
              TextFormField(
                key: const Key('veterinario-matricula'),
                controller: _matriculaController,
                decoration: const InputDecoration(
                  labelText: 'MatrÃ­cula',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: VeteSpacing.md),
              TextFormField(
                key: const Key('veterinario-telefono'),
                controller: _telefonoController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'TelÃ©fono',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: VeteSpacing.md),
              TextFormField(
                key: const Key('veterinario-email'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                validator: _validarEmail,
              ),
              const SizedBox(height: VeteSpacing.md),
              usuariosAsync.when(
                loading: () => const SizedBox(
                  height: 48,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Text(
                  ErrorFormatter.toUserMessage(error),
                  style: const TextStyle(color: Colors.red),
                ),
                data: (usuarios) {
                  final opciones = usuarios
                      .where(
                        (u) => u.rol == RolUsuario.veterinario && u.activo,
                      )
                      .toList();
                  if (_usuarioId != null &&
                      !opciones.any((u) => u.id == _usuarioId)) {
                    opciones.add(Usuario(
                      id: _usuarioId!,
                      nombre: _usuarioId!,
                      email: '',
                      rol: RolUsuario.veterinario,
                      fechaAlta: DateTime.now(),
                    ));
                  }
                  return DropdownButtonFormField<String?>(
                    key: const Key('veterinario-usuario-id'),
                    initialValue: _usuarioId,
                    decoration: const InputDecoration(
                      labelText: 'Usuario veterinario vinculado',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Sin vincular'),
                      ),
                      ...opciones.map(
                        (u) => DropdownMenuItem<String?>(
                          value: u.id,
                          child: Text('${u.nombre} (${u.email})'),
                        ),
                      ),
                    ],
                    onChanged: (valor) => setState(() => _usuarioId = valor),
                  );
                },
              ),
              const SizedBox(height: VeteSpacing.xl),
              ElevatedButton(
                key: const Key('veterinario-guardar'),
                onPressed: _guardando ? null : _guardar,
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(vertical: VeteSpacing.lg),
                ),
                child: _guardando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(widget.isEdit
                        ? 'Guardar cambios'
                        : 'Crear veterinario'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

