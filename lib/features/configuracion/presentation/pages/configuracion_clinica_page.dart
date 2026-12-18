import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/providers/image_picker_provider.dart';
import 'package:veteproyecto/core/providers/storage_provider.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/features/configuracion/application/providers/clinica_config_provider.dart';
import 'package:veteproyecto/features/configuracion/domain/entities/clinica_config.dart';

/// Edición de los datos institucionales de la clínica.
///
/// Estos datos son la fuente que consumen los recordatorios de WhatsApp y los
/// comprobantes/historia clínica exportados.
class ConfiguracionClinicaPage extends ConsumerStatefulWidget {
  const ConfiguracionClinicaPage({super.key});

  @override
  ConsumerState<ConfiguracionClinicaPage> createState() =>
      _ConfiguracionClinicaPageState();
}

class _ConfiguracionClinicaPageState
    extends ConsumerState<ConfiguracionClinicaPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _direccionController = TextEditingController();
  final _cuitController = TextEditingController();
  final _emailController = TextEditingController();
  final _logoController = TextEditingController();

  bool _sembrado = false;
  bool _guardando = false;
  bool _subiendoLogo = false;
  Uint8List? _logoBytes;

  @override
  void dispose() {
    _nombreController.dispose();
    _telefonoController.dispose();
    _direccionController.dispose();
    _cuitController.dispose();
    _emailController.dispose();
    _logoController.dispose();
    super.dispose();
  }

  void _sembrar(ClinicaConfig config) {
    if (_sembrado) return;
    _sembrado = true;
    _nombreController.text = config.nombre;
    _telefonoController.text = config.telefono;
    _direccionController.text = config.direccion ?? '';
    _cuitController.text = config.cuit ?? '';
    _emailController.text = config.email ?? '';
    _logoController.text = config.logoUrl ?? '';
  }

  String? _obligatorio(String? value, String campo) {
    if ((value ?? '').trim().isEmpty) return 'Ingresá $campo';
    return null;
  }

  String? _validarCuit(String? value) {
    final texto = (value ?? '').trim();
    if (texto.isEmpty) return null;
    final digitos = texto.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitos.length != 11) return 'El CUIT debe tener 11 dígitos';
    return null;
  }

  String? _validarEmail(String? value) {
    final texto = (value ?? '').trim();
    if (texto.isEmpty) return null;
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(texto)) return 'Ingresá un email válido';
    return null;
  }

  String? _validarUrl(String? value) {
    final texto = (value ?? '').trim();
    if (texto.isEmpty) return null;
    final uri = Uri.tryParse(texto);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return 'Ingresá una URL válida (http/https)';
    }
    return null;
  }

  String? _limpiar(String value) {
    final limpio = value.trim();
    return limpio.isEmpty ? null : limpio;
  }

  Future<void> _seleccionarYSubirLogo() async {
    if (_subiendoLogo) return;

    setState(() => _subiendoLogo = true);
    try {
      final bytes =
          await ref.read(imagePickerServiceProvider).pickAndCompressImage();

      if (bytes == null) {
        if (mounted) setState(() => _subiendoLogo = false);
        return;
      }

      if (mounted) setState(() => _logoBytes = bytes);

      final url = await ref
          .read(supabaseStorageServiceProvider)
          .subirLogoClinica(bytes: bytes);

      if (!mounted) return;
      _logoController.text = url;
      setState(() => _subiendoLogo = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Logo subido correctamente')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _subiendoLogo = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          key: const Key('snackbar_error_subir_logo'),
          content: Text(
            'No se pudo subir el logo: ${ErrorFormatter.toUserMessage(error)}',
          ),
        ),
      );
    }
  }

  Future<void> _guardar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final config = ClinicaConfig(
      nombre: _nombreController.text.trim(),
      telefono: _telefonoController.text.trim(),
      direccion: _limpiar(_direccionController.text),
      cuit: _limpiar(_cuitController.text),
      email: _limpiar(_emailController.text),
      logoUrl: _limpiar(_logoController.text),
    );

    setState(() => _guardando = true);
    try {
      await ref.read(clinicaConfigRepositoryProvider).guardarConfig(config);
      ref.invalidate(clinicaConfigProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Datos de la clínica guardados')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          key: const Key('snackbar_error_guardar_clinica'),
          content: Text('No se pudieron guardar los datos: $error'),
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final configAsync = ref.watch(clinicaConfigProvider);

    return Scaffold(
      appBar: const VeteAppBar(title: 'Datos de la clínica'),
      body: configAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text('Error al cargar los datos de la clínica: $error'),
        ),
        data: (config) {
          _sembrar(config);
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(VeteSpacing.lg),
              children: [
                Text(
                  'Información institucional',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: VeteSpacing.sm),
                TextFormField(
                  key: const Key('campo_nombre_clinica'),
                  controller: _nombreController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la clínica',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _obligatorio(value, 'el nombre'),
                ),
                const SizedBox(height: VeteSpacing.md),
                TextFormField(
                  key: const Key('campo_telefono_clinica'),
                  controller: _telefonoController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Teléfono',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _obligatorio(value, 'el teléfono'),
                ),
                const SizedBox(height: VeteSpacing.md),
                TextFormField(
                  key: const Key('campo_direccion_clinica'),
                  controller: _direccionController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Dirección',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: VeteSpacing.md),
                TextFormField(
                  key: const Key('campo_cuit_clinica'),
                  controller: _cuitController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'CUIT',
                    helperText: 'Opcional. 11 dígitos, con o sin guiones.',
                    border: OutlineInputBorder(),
                  ),
                  validator: _validarCuit,
                ),
                const SizedBox(height: VeteSpacing.md),
                TextFormField(
                  key: const Key('campo_email_clinica'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                  validator: _validarEmail,
                ),
                const SizedBox(height: VeteSpacing.md),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    key: const Key('btn_seleccionar_logo_clinica'),
                    onPressed:
                        _subiendoLogo ? null : _seleccionarYSubirLogo,
                    icon: _subiendoLogo
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload_file),
                    label: Text(
                      _subiendoLogo
                          ? 'Subiendo logo...'
                          : 'Seleccionar / Subir Logo',
                    ),
                  ),
                ),
                const SizedBox(height: VeteSpacing.xs),
                Text(
                  'Elegí un archivo PNG o JPG. Se sube automáticamente y '
                  'completa la URL del logo.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: VeteSpacing.md),
                TextFormField(
                  key: const Key('campo_logo_clinica'),
                  controller: _logoController,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Logo (URL)',
                    helperText:
                        'Opcional. Podés editar la URL pública http/https.',
                    border: OutlineInputBorder(),
                  ),
                  validator: _validarUrl,
                  onChanged: (_) => setState(() => _logoBytes = null),
                ),
                const SizedBox(height: VeteSpacing.md),
                _LogoPreview(
                  url: _logoController.text.trim(),
                  bytes: _logoBytes,
                ),
                const SizedBox(height: VeteSpacing.xl),
                FilledButton(
                  key: const Key('btn_guardar_clinica'),
                  onPressed: _guardando ? null : _guardar,
                  child: _guardando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Guardar'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _LogoPreview extends StatelessWidget {
  final String url;
  final Uint8List? bytes;

  const _LogoPreview({required this.url, this.bytes});

  @override
  Widget build(BuildContext context) {
    final localBytes = bytes;

    if (localBytes == null) {
      if (url.isEmpty) return const SizedBox.shrink();

      final uri = Uri.tryParse(url);
      if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
        return const SizedBox.shrink();
      }
    }

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxHeight: 120),
        padding: const EdgeInsets.all(VeteSpacing.sm),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).dividerColor),
          borderRadius: BorderRadius.circular(VeteRadii.md),
        ),
        child: localBytes != null
            ? Image.memory(
                localBytes,
                key: const Key('preview_logo_clinica'),
                height: 96,
                fit: BoxFit.contain,
              )
            : Image.network(
                url,
                key: const Key('preview_logo_clinica'),
                height: 96,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const SizedBox(
                  height: 96,
                  child: Center(
                    child: Text('No se pudo cargar el logo'),
                  ),
                ),
              ),
      ),
    );
  }
}
