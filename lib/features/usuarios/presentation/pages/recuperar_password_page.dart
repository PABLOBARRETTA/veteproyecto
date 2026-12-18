import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/tokens/vete_spacing.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/exceptions/usuario_exceptions.dart';

/// Pantalla para solicitar el email de recuperación de contraseña.
///
/// El usuario ingresa su email y Supabase le envía un enlace. Por seguridad el
/// mensaje de éxito es neutro: no revela si la cuenta existe.
class RecuperarPasswordPage extends ConsumerStatefulWidget {
  const RecuperarPasswordPage({super.key});

  @override
  ConsumerState<RecuperarPasswordPage> createState() =>
      _RecuperarPasswordPageState();
}

class _RecuperarPasswordPageState extends ConsumerState<RecuperarPasswordPage> {
  static const int _cooldownSegundos = 60;

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  Timer? _cooldownTimer;
  int _cooldownRestante = 0;
  bool _enviando = false;
  bool _enviado = false;
  String? _error;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailController.dispose();
    super.dispose();
  }

  void _iniciarCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownRestante = _cooldownSegundos);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownRestante <= 1) {
        timer.cancel();
        setState(() => _cooldownRestante = 0);
      } else {
        setState(() => _cooldownRestante -= 1);
      }
    });
  }

  Future<void> _enviar() async {
    if (_cooldownRestante > 0) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _enviando = true;
      _error = null;
    });

    try {
      await ref.read(solicitarRecuperacionPasswordUseCaseProvider)(
        email: _emailController.text,
      );
      if (!mounted) return;
      setState(() => _enviado = true);
      _iniciarCooldown();
    } on UsuarioException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
      _iniciarCooldown();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Error al enviar el email: $e');
      _iniciarCooldown();
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const VeteAppBar(title: 'Recuperar contraseña'),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(VeteSpacing.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: VeteCard(
              padding: const EdgeInsets.all(VeteSpacing.lg),
              child: _enviado ? _buildConfirmacion(context) : _buildFormulario(),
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
        const Icon(Icons.mark_email_read_outlined, size: 56),
        const SizedBox(height: VeteSpacing.lg),
        Text(
          'Revisá tu correo',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: VeteSpacing.md),
        Text(
          'Si ${_emailController.text.trim()} está registrado, te enviamos un '
          'enlace para restablecer tu contraseña. Revisá también la carpeta de '
          'spam.',
          textAlign: TextAlign.center,
        ),
        if (_cooldownRestante > 0) ...[
          const SizedBox(height: VeteSpacing.md),
          Text(
            'Podés volver a solicitarlo en ${_cooldownRestante}s.',
            key: const Key('recuperar_password_cooldown'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: VeteSpacing.xl),
        OutlinedButton(
          onPressed: () => context.go('/login'),
          child: const Text('Volver a iniciar sesión'),
        ),
      ],
    );
  }

  Widget _buildFormulario() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '¿Olvidaste tu contraseña?',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: VeteSpacing.md),
          const Text(
            'Ingresá el email de tu cuenta y te enviaremos un enlace para '
            'crear una nueva contraseña.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: VeteSpacing.xl),
          TextFormField(
            controller: _emailController,
            autofillHints: const [AutofillHints.email],
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) {
              if (!_enviando && _cooldownRestante == 0) _enviar();
            },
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
          if (_error != null) ...[
            const SizedBox(height: VeteSpacing.md),
            Text(
              _error!,
              key: const Key('recuperar_password_error'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: VeteSpacing.xl),
          ElevatedButton(
            onPressed: (_enviando || _cooldownRestante > 0) ? null : _enviar,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: VeteSpacing.lg),
            ),
            child: _enviando
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _cooldownRestante > 0
                        ? 'Reenviar en ${_cooldownRestante}s'
                        : 'Enviar enlace',
                  ),
          ),
          const SizedBox(height: VeteSpacing.md),
          TextButton(
            onPressed: () => context.go('/login'),
            child: const Text('Volver a iniciar sesión'),
          ),
        ],
      ),
    );
  }
}
