import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';

/// Formulario de inicio de sesión local (REQ-060).
///
/// Con credenciales válidas abre la sesión y navega a `/mascotas`. Los errores
/// de negocio se muestran en línea: "Credenciales inválidas" o "Usuario
/// inactivo. Contactá al administrador".
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _cargando = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _ingresar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      await ref.read(sesionProvider.notifier).login(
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
      setState(() => _error = 'Error al iniciar sesión: $e');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<VeteColors>()!;

    return Scaffold(
      body: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              color: const Color(0xFF011B38),
            ),
            Image.asset(
              'assets/images/pantallavet.png',
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final esEscritorio = constraints.maxWidth >= 900;
                  final paddingIzquierdo =
                      esEscritorio ? 72.0 : VeteSpacing.lg;
                  final paddingDerecho =
                      esEscritorio ? 112.0 : VeteSpacing.lg;
                  final anchoDisponible =
                      constraints.maxWidth - paddingIzquierdo - paddingDerecho;
                  final anchoTarjeta =
                      anchoDisponible.clamp(0.0, 480.0).toDouble();

                  final tarjeta = SizedBox(
                    width: anchoTarjeta,
                    child: _buildCard(context, colors),
                  );

                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      paddingIzquierdo,
                      VeteSpacing.lg,
                      paddingDerecho,
                      VeteSpacing.lg,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight:
                            constraints.maxHeight - VeteSpacing.lg * 2,
                      ),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: tarjeta,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, VeteColors colors) {
    final theme = Theme.of(context);
    final estiloEnlace = TextButton.styleFrom(
      foregroundColor: colors.textPrimary,
    );

    return VeteCard(
      elevation: 8,
      padding: const EdgeInsets.all(VeteSpacing.xxl),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Acceso al Sistema',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: VeteSpacing.xl),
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
                if (!_cargando) _ingresar();
              },
              decoration: InputDecoration(
                labelText: 'Contraseña',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: () {
                    setState(() => _obscurePassword = !_obscurePassword);
                  },
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility
                        : Icons.visibility_off,
                  ),
                  tooltip: _obscurePassword ? 'Mostrar' : 'Ocultar',
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'La contraseña es obligatoria';
                }
                return null;
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: VeteSpacing.md),
              Text(
                _error!,
                key: const Key('login_error'),
                style: TextStyle(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: VeteSpacing.xl),
            ElevatedButton(
              onPressed: _cargando ? null : _ingresar,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: colors.onAccent,
                padding: const EdgeInsets.symmetric(
                  vertical: VeteSpacing.xl,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(VeteRadii.md),
                ),
              ),
              child: _cargando
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Ingresar',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
            const SizedBox(height: VeteSpacing.sm),
            TextButton(
              style: estiloEnlace,
              onPressed: _cargando
                  ? null
                  : () => context.push('/recuperar-password'),
              child: const Text('¿Olvidaste tu contraseña?'),
            ),
            TextButton(
              style: estiloEnlace,
              onPressed: _cargando
                  ? null
                  : () {
                      showDialog<void>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Registrar veterinaria'),
                          content: const Text(
                            'Para registrar y dar de alta una nueva veterinaria, '
                            'ponete en contacto al teléfono de soporte: 02302-456891.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(),
                              child: const Text('Entendido'),
                            ),
                          ],
                        ),
                      );
                    },
              child: const Text(
                '¿Querés registrar tu veterinaria? Contactanos',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
