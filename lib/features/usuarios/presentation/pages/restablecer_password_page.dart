import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/tokens/vete_spacing.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/restablecer_password_usecase.dart';

/// Pantalla para fijar la nueva contraseña tras abrir el enlace de recuperación.
///
/// Supabase deja una sesión de recuperación activa; con ella se llama a
/// `updateUser`. Al terminar se cierra esa sesión y se invita a iniciar sesión
/// con la contraseña nueva.
class RestablecerPasswordPage extends ConsumerStatefulWidget {
  const RestablecerPasswordPage({super.key});

  @override
  ConsumerState<RestablecerPasswordPage> createState() =>
      _RestablecerPasswordPageState();
}

class _RestablecerPasswordPageState
    extends ConsumerState<RestablecerPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _guardando = false;
  bool _actualizada = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _actualizar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _guardando = true;
      _error = null;
    });

    try {
      await ref.read(restablecerPasswordUseCaseProvider)(
        password: _passwordController.text,
      );
      await ref.read(sesionProvider.notifier).cerrarSesionRecuperacion();
      if (!mounted) return;
      setState(() => _actualizada = true);
    } on UsuarioException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Error al actualizar la contraseña: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _cancelar() async {
    await ref.read(sesionProvider.notifier).cerrarSesionRecuperacion();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const VeteAppBar(title: 'Nueva contraseña'),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(VeteSpacing.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: VeteCard(
              padding: const EdgeInsets.all(VeteSpacing.lg),
              child: _actualizada
                  ? _buildConfirmacion(context)
                  : _buildFormulario(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConfirmacion(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.check_circle_outline, size: 56),
        const SizedBox(height: VeteSpacing.lg),
        Text(
          'Contraseña actualizada',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: VeteSpacing.md),
        const Text(
          'Ya podés iniciar sesión con tu nueva contraseña.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: VeteSpacing.xl),
        ElevatedButton(
          onPressed: () => context.go('/login'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: VeteSpacing.lg),
          ),
          child: const Text('Ir a iniciar sesión'),
        ),
      ],
    );
  }

  Widget _buildFormulario(BuildContext context) {
    final password = _passwordController.text;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Creá tu nueva contraseña',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: VeteSpacing.xl),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Nueva contraseña',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword ? Icons.visibility : Icons.visibility_off,
                ),
                tooltip: _obscurePassword ? 'Mostrar' : 'Ocultar',
              ),
            ),
            validator: (value) {
              final actual = value ?? '';
              if (actual.isEmpty) {
                return 'La contraseña es obligatoria';
              }
              if (!RestablecerPasswordUseCase.esPasswordSegura(actual)) {
                return 'La contraseña no cumple los requisitos de seguridad';
              }
              return null;
            },
          ),
          const SizedBox(height: VeteSpacing.md),
          _RequisitoPassword(
            key: const Key('req_min_length'),
            label: 'Mínimo 8 caracteres',
            cumplido: RestablecerPasswordUseCase.tieneMinLength(password),
          ),
          _RequisitoPassword(
            key: const Key('req_mayuscula'),
            label: 'Al menos una mayúscula',
            cumplido: RestablecerPasswordUseCase.tieneMayuscula(password),
          ),
          _RequisitoPassword(
            key: const Key('req_numero'),
            label: 'Al menos un número',
            cumplido: RestablecerPasswordUseCase.tieneNumero(password),
          ),
          _RequisitoPassword(
            key: const Key('req_especial'),
            label: 'Al menos un carácter especial',
            cumplido: RestablecerPasswordUseCase.tieneEspecial(password),
          ),
          const SizedBox(height: VeteSpacing.md),
          TextFormField(
            controller: _confirmController,
            obscureText: _obscureConfirm,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) {
              if (!_guardando) _actualizar();
            },
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Confirmar contraseña',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() => _obscureConfirm = !_obscureConfirm);
                },
                icon: Icon(
                  _obscureConfirm ? Icons.visibility : Icons.visibility_off,
                ),
                tooltip: _obscureConfirm ? 'Mostrar' : 'Ocultar',
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Confirmá la contraseña';
              }
              if (value != _passwordController.text) {
                return 'Las contraseñas no coinciden';
              }
              return null;
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: VeteSpacing.md),
            Text(
              _error!,
              key: const Key('restablecer_password_error'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: VeteSpacing.xl),
          ElevatedButton(
            onPressed: _guardando ? null : _actualizar,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: VeteSpacing.lg),
            ),
            child: _guardando
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Actualizar contraseña'),
          ),
          const SizedBox(height: VeteSpacing.md),
          TextButton(
            onPressed: _guardando ? null : _cancelar,
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
  }
}

class _RequisitoPassword extends StatelessWidget {
  final String label;
  final bool cumplido;

  const _RequisitoPassword({
    super.key,
    required this.label,
    required this.cumplido,
  });

  @override
  Widget build(BuildContext context) {
    final color = cumplido
        ? Colors.green.shade700
        : Theme.of(context).colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(bottom: VeteSpacing.xs),
      child: Row(
        children: [
          Icon(
            cumplido ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: color,
          ),
          const SizedBox(width: VeteSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    decoration: cumplido ? TextDecoration.lineThrough : null,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
