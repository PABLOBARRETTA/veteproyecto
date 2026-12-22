import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/ui/tokens/vete_spacing.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/usuario.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';

class UsuarioFormPage extends ConsumerStatefulWidget {
  final String? usuarioId;
  final Usuario? initialUsuario;

  const UsuarioFormPage({super.key, this.usuarioId, this.initialUsuario});

  bool get isEdit => usuarioId != null;

  @override
  ConsumerState<UsuarioFormPage> createState() => _UsuarioFormPageState();
}

class _UsuarioFormPageState extends ConsumerState<UsuarioFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  RolUsuario _rol = RolUsuario.recepcionista;
  bool _activo = true;
  bool _obscurePassword = true;
  bool _guardando = false;
  bool _cargando = false;
  String? _errorCarga;
  Usuario? _original;

  @override
  void initState() {
    super.initState();
    if (widget.initialUsuario != null) {
      _applyUsuario(widget.initialUsuario!);
    } else if (widget.isEdit) {
      _cargando = true;
      _cargar();
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _applyUsuario(Usuario usuario) {
    _original = usuario;
    _nombreController.text = usuario.nombre;
    _emailController.text = usuario.email;
    _rol = usuario.rol;
    _activo = usuario.activo;
  }

  Future<void> _cargar() async {
    try {
      final usuario =
          await ref.read(usuariosRepositoryProvider).getById(widget.usuarioId!);
      if (!mounted) return;
      if (usuario == null) {
        setState(() {
          _errorCarga = 'Usuario no encontrado';
          _cargando = false;
        });
        return;
      }
      setState(() {
        _applyUsuario(usuario);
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

  String _displayError(Object error) {
    if (error is UsuarioException) return error.message;
    return ErrorFormatter.toUserMessage(error);
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.isEdit && _original == null) return;

    setState(() => _guardando = true);
    try {
      if (!widget.isEdit) {
        await ref.read(crearUsuarioUseCaseProvider).call(
              nombre: _nombreController.text,
              email: _emailController.text,
              password: _passwordController.text,
              rol: _rol,
            );
      } else {
        final nuevaPassword = _passwordController.text.trim();
        await ref.read(actualizarUsuarioUseCaseProvider).call(
              id: widget.usuarioId!,
              nombre: _nombreController.text,
              email: _emailController.text,
              rol: _rol,
              activo: _activo,
              nuevaPassword: nuevaPassword.isEmpty ? null : nuevaPassword,
            );
      }

      ref.invalidate(usuariosListProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEdit
              ? 'Usuario actualizado'
              : 'Usuario creado'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_displayError(e)),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(
        appBar: VeteAppBar(title: 'Editar usuario'),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_errorCarga != null) {
      return Scaffold(
        appBar: const VeteAppBar(title: 'Editar usuario'),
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

    return Scaffold(
      appBar: VeteAppBar(
        title: widget.isEdit ? 'Editar usuario' : 'Nuevo usuario',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(VeteSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('usuario-nombre'),
                controller: _nombreController,
                decoration: const InputDecoration(
                  labelText: 'Nombre *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'El nombre es obligatorio'
                    : null,
              ),
              const SizedBox(height: VeteSpacing.md),
              TextFormField(
                key: const Key('usuario-email'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'El email es obligatorio'
                    : null,
              ),
              const SizedBox(height: VeteSpacing.md),
              DropdownButtonFormField<RolUsuario>(
                key: const Key('usuario-rol'),
                initialValue: _rol,
                decoration: const InputDecoration(
                  labelText: 'Rol *',
                  border: OutlineInputBorder(),
                ),
                items: RolUsuario.values
                    .map((r) => DropdownMenuItem(
                          value: r,
                          child: Text(r.label),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _rol = v);
                },
              ),
              const SizedBox(height: VeteSpacing.md),
              if (widget.isEdit)
                SwitchListTile(
                  key: const Key('usuario-activo'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Usuario activo'),
                  value: _activo,
                  onChanged: (v) => setState(() => _activo = v),
                ),
              if (widget.isEdit) const SizedBox(height: VeteSpacing.sm),
              TextFormField(
                key: const Key('usuario-password'),
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: widget.isEdit
                      ? 'Nueva contraseña (opcional)'
                      : 'Contraseña *',
                  helperText: widget.isEdit
                      ? 'Dejar vacío para no cambiarla'
                      : 'Mínimo 8 caracteres',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    key: const Key('usuario-password-visibility'),
                    onPressed: () {
                      setState(() =>
                          _obscurePassword = !_obscurePassword);
                    },
                    icon: Icon(_obscurePassword
                        ? Icons.visibility
                        : Icons.visibility_off),
                    tooltip:
                        _obscurePassword ? 'Mostrar contraseña' : 'Ocultar contraseña',
                  ),
                ),
                validator: (v) {
                  if (!widget.isEdit) {
                    if (v == null || v.length < 8) {
                      return 'La contraseña debe tener al menos 8 caracteres';
                    }
                  } else if (v != null && v.isNotEmpty && v.length < 8) {
                    return 'La contraseña debe tener al menos 8 caracteres';
                  }
                  return null;
                },
              ),
              const SizedBox(height: VeteSpacing.xl),
              ElevatedButton(
                key: const Key('usuario-guardar'),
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
                    : Text(widget.isEdit ? 'Guardar cambios' : 'Crear usuario'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
