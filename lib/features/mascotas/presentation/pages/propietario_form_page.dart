import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/core/ui/tokens/vete_spacing.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/propietario_exceptions.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

class PropietarioFormPage extends ConsumerStatefulWidget {
  final String? propietarioId;

  const PropietarioFormPage({super.key, this.propietarioId});

  @override
  ConsumerState<PropietarioFormPage> createState() =>
      _PropietarioFormPageState();
}

class _PropietarioFormPageState extends ConsumerState<PropietarioFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _apellidoController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _emailController = TextEditingController();
  final _dniController = TextEditingController();
  final _direccionController = TextEditingController();
  final _cuitController = TextEditingController();
  CondicionIva? _condicionIva;
  bool _guardando = false;

  Propietario? _propietarioOriginal;
  bool _cargandoPropietario = false;
  String? _errorCarga;

  bool get _isEdit => widget.propietarioId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _cargandoPropietario = true;
      _cargarPropietario();
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _apellidoController.dispose();
    _telefonoController.dispose();
    _emailController.dispose();
    _dniController.dispose();
    _direccionController.dispose();
    _cuitController.dispose();
    super.dispose();
  }

  Future<void> _cargarPropietario() async {
    try {
      final propietario =
          await ref.read(getPropietarioByIdProvider(widget.propietarioId!).future);
      if (!mounted) return;

      if (propietario == null) {
        setState(() {
          _errorCarga = 'Cliente no encontrado';
          _cargandoPropietario = false;
        });
        return;
      }

      setState(() {
        _propietarioOriginal = propietario;
        _nombreController.text = propietario.nombre;
        _apellidoController.text = propietario.apellido;
        _telefonoController.text = propietario.telefono;
        _dniController.text = propietario.dni ?? '';
        _emailController.text = propietario.email ?? '';
        _direccionController.text = propietario.direccion ?? '';
        _cuitController.text = propietario.cuit ?? '';
        _condicionIva = propietario.condicionIva;
        _cargandoPropietario = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorCarga = ErrorFormatter.toUserMessage(e);
        _cargandoPropietario = false;
      });
    }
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

  String? _validateCuit(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Campo opcional
    }

    final regex = RegExp(r'^\d{11}$');
    if (!regex.hasMatch(value)) {
      return 'CUIT debe contener 11 dígitos numéricos';
    }

    return null;
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isEdit && _propietarioOriginal == null) return;

    setState(() => _guardando = true);

    try {
      if (_isEdit) {
        final dni = _dniController.text.trim();
        final email = _emailController.text.trim();
        final direccion = _direccionController.text.trim();
        final cuit = _cuitController.text.trim();

        final actualizado = _propietarioOriginal!.copyWith(
          nombre: _nombreController.text.trim(),
          apellido: _apellidoController.text.trim(),
          telefono: _telefonoController.text.trim(),
          dni: dni.isEmpty ? null : dni,
          clearDni: dni.isEmpty,
          email: email.isEmpty ? null : email,
          clearEmail: email.isEmpty,
          direccion: direccion.isEmpty ? null : direccion,
          clearDireccion: direccion.isEmpty,
          cuit: cuit.isEmpty ? null : cuit,
          clearCuit: cuit.isEmpty,
          condicionIva: _condicionIva,
          clearCondicionIva: _condicionIva == null,
        );

        await ref.read(updatePropietarioUseCaseProvider).call(actualizado);
        invalidatePropietariosProviders(
          ref.invalidate,
          propietarioId: widget.propietarioId,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cliente actualizado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop();
        }
      } else {
        final propietario = Propietario(
          id: Uuid().v4(),
          nombre: _nombreController.text.trim(),
          apellido: _apellidoController.text.trim(),
          telefono: _telefonoController.text.trim(),
          email: _emailController.text.trim().isEmpty
              ? null
              : _emailController.text.trim(),
          dni: _dniController.text.isEmpty ? null : _dniController.text,
          direccion:
              _direccionController.text.isEmpty ? null : _direccionController.text,
          cuit: _cuitController.text.isEmpty ? null : _cuitController.text.trim(),
          condicionIva: _condicionIva,
          fechaAlta: DateTime.now(),
        );

        await ref.read(createPropietarioUseCaseProvider).call(propietario);
        invalidatePropietariosProviders(ref.invalidate);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cliente registrado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop();
        }
      }
    } on PropietarioValidationException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorFormatter.toUserMessage(e)),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargandoPropietario) {
      return const Scaffold(
        appBar: VeteAppBar(title: 'Editar Cliente'),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorCarga != null) {
      return Scaffold(
        appBar: const VeteAppBar(title: 'Editar Cliente'),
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
        title: _isEdit ? 'Editar Cliente' : 'Nuevo Cliente',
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
                  prefixIcon: Icon(Icons.home,
                  color: Theme.of(context).extension<VeteColors>()!.accent),
                  alignLabelWithHint: true,
                ),
                keyboardType: TextInputType.streetAddress,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.words,
              ),
              SizedBox(height: VeteSpacing.lg),
              TextFormField(
                controller: _cuitController,
                decoration: InputDecoration(
                  labelText: 'CUIT',
                  hintText: 'Ej: 20123456789',
                  border: const OutlineInputBorder(),
                  prefixIcon: Icon(Icons.receipt_long,
                      color: Theme.of(context).extension<VeteColors>()!.accent),
                ),
                keyboardType: TextInputType.number,
                maxLength: 11,
                validator: _validateCuit,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<CondicionIva?>(
                initialValue: _condicionIva,
                decoration: InputDecoration(
                  labelText: 'Condición frente al IVA',
                  border: const OutlineInputBorder(),
                  prefixIcon: Icon(Icons.account_balance,
                      color: Theme.of(context).extension<VeteColors>()!.accent),
                ),
                items: [
                  const DropdownMenuItem<CondicionIva?>(
                    value: null,
                    child: Text('Sin especificar'),
                  ),
                  ...CondicionIva.values.map(
                    (condicion) => DropdownMenuItem<CondicionIva?>(
                      value: condicion,
                      child: Text(condicion.displayName),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => _condicionIva = value),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _guardando ? null : _guardar,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _guardando
                    ? const CircularProgressIndicator()
                    : const Text('Guardar Cliente'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
