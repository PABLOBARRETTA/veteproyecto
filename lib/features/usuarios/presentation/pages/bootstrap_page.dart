import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/tokens/vete_spacing.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';
import 'package:veteproyecto/features/usuarios/domain/usecases/bootstrap_admin_usecase.dart';

/// Alta del primer Administrador (REQ-063).
///
/// Solo está disponible cuando la base no tiene usuarios. Si ya existe al
/// menos una cuenta, muestra un aviso y no permite crear otra.
class BootstrapPage extends ConsumerStatefulWidget {
  const BootstrapPage({super.key});

  @override
  ConsumerState<BootstrapPage> createState() => _BootstrapPageState();
}

class _BootstrapPageState extends ConsumerState<BootstrapPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _cargando = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _nombreController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _crearAdministrador() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      await ref.read(sesionProvider.notifier).bootstrap(
            nombre: _nombreController.text,
            email: _emailController.text,
            password: _passwordController.text,
          );

      if (!mounted) return;
      context.go('/mascotas');
    } on UsuarioException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Error al crear el administrador: $e');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hayUsuarios = ref.watch(hayUsuariosProvider);

    if (hayUsuarios) {
      return Scaffold(
        appBar: const VeteAppBar(title: 'Configuración inicial'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(VeteSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 64),
                const SizedBox(height: VeteSpacing.lg),
                const Text(
                  'La configuración inicial ya fue completada',
                  key: Key('bootstrap_no_disponible'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: VeteSpacing.lg),
                ElevatedButton(
                  onPressed: () => context.go('/login'),
                  child: const Text('Ir al inicio de sesión'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: const VeteAppBar(title: 'Configuración inicial'),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(VeteSpacing.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: VeteCard(
              padding: const EdgeInsets.all(VeteSpacing.lg),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Crear el primer Administrador',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: VeteSpacing.md),
                    const Text(
                      'Todavía no hay usuarios. Esta cuenta tendrá acceso '
                      'completo al sistema.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: VeteSpacing.xl),
                    TextFormField(
                      controller: _nombreController,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nombre',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'El nombre es obligatorio';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: VeteSpacing.md),
                    TextFormField(
                      controller: _emailController,
                      autofillHints: const [AutofillHints.email],
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'El email es obligatorio';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: VeteSpacing.md),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {
                        if (!_cargando) _crearAdministrador();
                      },
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        helperText: 'Mínimo 8 caracteres',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          key: const Key('bootstrap-password-visibility'),
                          onPressed: () {
                            setState(() =>
                                _obscurePassword = !_obscurePassword);
                          },
                          icon: Icon(_obscurePassword
                              ? Icons.visibility
                              : Icons.visibility_off),
                          tooltip: _obscurePassword
                              ? 'Mostrar contraseña'
                              : 'Ocultar contraseña',
                        ),
                      ),
                      validator: (value) {
                        if (value == null ||
                            value.length <
                                BootstrapAdminUseCase.passwordMinLength) {
                          return 'La contraseña debe tener al menos 8 caracteres';
                        }
                        return null;
                      },
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: VeteSpacing.md),
                      Text(
                        _error!,
                        key: const Key('bootstrap_error'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: VeteSpacing.xl),
                    ElevatedButton(
                      onPressed: _cargando ? null : _crearAdministrador,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          vertical: VeteSpacing.lg,
                        ),
                      ),
                      child: _cargando
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Crear administrador'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
