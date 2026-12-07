import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/providers/storage_provider.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/core/ui/tokens/vete_spacing.dart';
import 'package:veteproyecto/core/ui/widgets/vete_image_picker.dart';
import 'package:veteproyecto/core/ui/widgets/widgets.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/mascota_exceptions.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';

class MascotaFormPage extends ConsumerStatefulWidget {
  final String? mascotaId;

  const MascotaFormPage({super.key, this.mascotaId});

  bool get isEditMode => mascotaId != null;

  @override
  ConsumerState<MascotaFormPage> createState() => _MascotaFormPageState();
}

class _MascotaFormPageState extends ConsumerState<MascotaFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _razaController = TextEditingController();
  final _pesoController = TextEditingController();

  Especie _especie = Especie.perro;
  Sexo _sexo = Sexo.macho;
  Propietario? _propietarioSeleccionado;
  DateTime? _fechaNacimiento;
  String? _fotoUrl;
  Uint8List? _fotoBytes;
  bool _fotoChanged = false;
  bool _guardando = false;

  Mascota? _mascotaOriginal;
  bool _cargandoMascota = false;
  String? _errorCarga;

  bool get _isEdit => widget.mascotaId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _cargandoMascota = true;
      _cargarMascota();
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _razaController.dispose();
    _pesoController.dispose();
    super.dispose();
  }

  Future<void> _cargarMascota() async {
    try {
      final mascota =
          await ref.read(mascotaByIdProvider(widget.mascotaId!).future);
      if (!mounted) return;

      if (mascota == null) {
        setState(() {
          _errorCarga = 'Mascota no encontrada';
          _cargandoMascota = false;
        });
        return;
      }

      Propietario? propietario;
      try {
        final propietarios = await ref.read(propietariosListProvider.future);
        for (final p in propietarios) {
          if (p.id == mascota.propietarioId) {
            propietario = p;
            break;
          }
        }
      } catch (_) {
        propietario = null;
      }
      if (!mounted) return;

      setState(() {
        _mascotaOriginal = mascota;
        _nombreController.text = mascota.nombre;
        _razaController.text = mascota.raza ?? '';
        _pesoController.text = mascota.peso?.toString() ?? '';
        _especie = mascota.especie;
        _sexo = mascota.sexo;
        _fechaNacimiento = mascota.fechaNacimiento;
        _fotoUrl = mascota.foto;
        _propietarioSeleccionado = propietario;
        _cargandoMascota = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorCarga = ErrorFormatter.toUserMessage(e);
        _cargandoMascota = false;
      });
    }
  }

  Future<void> _selectFechaNacimiento() async {
    final selected = await showDatePicker(
      context: context,
      locale: const Locale('es'),
      initialDate: _fechaNacimiento ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              //primary: VeteColors.accent,
              primary: Theme.of(context).extension<VeteColors>()!.accent,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selected != null) {
      setState(() => _fechaNacimiento = selected);
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isEdit) {
      if (_mascotaOriginal == null) return;
    } else if (_propietarioSeleccionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seleccioná un cliente')),
      );
      return;
    }

    setState(() => _guardando = true);

    final raza = _razaController.text.trim();
    final mascotaId = _mascotaOriginal?.id ?? const Uuid().v4();

    String? foto;
    if (_fotoChanged) {
      if (_fotoBytes != null) {
        try {
          foto = await ref.read(supabaseStorageServiceProvider).subirFotoMascota(
                mascotaId: mascotaId,
                bytes: _fotoBytes!,
              );
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(ErrorFormatter.toUserMessage(e))),
            );
          }
          if (mounted) setState(() => _guardando = false);
          return;
        }
      }
    } else {
      foto = _mascotaOriginal?.foto;
    }

    try {
      if (_isEdit) {
        final original = _mascotaOriginal!;
        final mascota = Mascota(
          id: original.id,
          nombre: _nombreController.text.trim(),
          especie: _especie,
          sexo: _sexo,
          propietarioId: original.propietarioId,
          raza: raza.isEmpty ? null : raza,
          peso: double.tryParse(_pesoController.text),
          fechaNacimiento: _fechaNacimiento,
          foto: foto,
          estado: original.estado,
          fechaAlta: original.fechaAlta,
          fechaBaja: original.fechaBaja,
        );

        await ref.read(updateMascotaUseCaseProvider).call(mascota);
        ref.invalidate(mascotasListProvider);
        ref.invalidate(mascotasSearchProvider);
        ref.invalidate(mascotasPagedProvider);
        ref.invalidate(mascotaByIdProvider(mascota.id));

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Mascota actualizada exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop();
        }
      } else {
        final mascota = Mascota(
          id: mascotaId,
          nombre: _nombreController.text.trim(),
          especie: _especie,
          sexo: _sexo,
          propietarioId: _propietarioSeleccionado!.id,
          raza: raza.isEmpty ? null : raza,
          peso: double.tryParse(_pesoController.text),
          fechaNacimiento: _fechaNacimiento,
          foto: foto,
          fechaAlta: DateTime.now(),
        );

        await ref.read(createMascotaUseCaseProvider).call(mascota);
        ref.invalidate(mascotasListProvider);
        ref.invalidate(mascotasSearchProvider);
        ref.invalidate(mascotasPagedProvider);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Mascota registrada exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop();
        }
      }
    } on MascotaValidationException catch (e) {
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
    if (_cargandoMascota) {
      return const Scaffold(
        appBar: VeteAppBar(title: 'Editar Mascota'),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorCarga != null) {
      return Scaffold(
        appBar: const VeteAppBar(title: 'Editar Mascota'),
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

    final propietariosAsync = ref.watch(propietariosListProvider);

    return Scaffold(
      appBar: VeteAppBar(
        title: _isEdit ? 'Editar Mascota' : 'Nueva Mascota',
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
                maxLength: 50,
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'El nombre es obligatorio';
                  if (value.length > 50) return 'Máximo 50 caracteres';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<Especie>(
                initialValue: _especie,
                decoration: const InputDecoration(
                  labelText: 'Especie *',
                  border: OutlineInputBorder(),
                ),
                items: Especie.values
                    .map((e) => DropdownMenuItem(value: e, child: Text(e.name)))
                    .toList(),
                onChanged: (v) => setState(() => _especie = v!),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<Sexo>(
                initialValue: _sexo,
                decoration: const InputDecoration(
                  labelText: 'Sexo *',
                  border: OutlineInputBorder(),
                ),
                items: Sexo.values
                    .map((e) => DropdownMenuItem(value: e, child: Text(e.name)))
                    .toList(),
                onChanged: (v) => setState(() => _sexo = v!),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _razaController,
                maxLength: 50,
                decoration: const InputDecoration(
                  labelText: 'Raza (opcional)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.length > 50) return 'Máximo 50 caracteres';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pesoController,
                decoration: const InputDecoration(
                  labelText: 'Peso en kg (opcional)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.isEmpty) return null;
                  final value = double.tryParse(v);
                  if (value == null) return 'Ingresá un número válido';
                  if (value <= 0) return 'El peso debe ser positivo';
                  if (value > 999.99) return 'Peso máximo: 999.99 kg';
                  return null;
                },
              ),
              SizedBox(height: VeteSpacing.lg),
              GestureDetector(
                onTap: _selectFechaNacimiento,
                child: AbsorbPointer(
                  child: TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Fecha de Nacimiento',
                      hintText: 'Seleccionar fecha',
                      border: const OutlineInputBorder(),
                      //suffixIcon: Icon(Icons.calendar_today, color: VeteColors.accent),
                      suffixIcon: Icon(Icons.calendar_today, 
                      color: Theme.of(context).extension<VeteColors>()!.accent),
                    ),
                    controller: TextEditingController(
                      text: _fechaNacimiento != null
                          ? DateFormat('dd/MM/yyyy').format(_fechaNacimiento!)
                          : '',
                    ),
                  ),
                ),
              ),
              SizedBox(height: VeteSpacing.lg),
              Text(
                'Foto de la mascota',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: VeteSpacing.md),
              VeteImagePicker(
                onImageSelected: (bytes) {
                  setState(() {
                    _fotoBytes = bytes;
                    _fotoChanged = true;
                  });
                },
                initialImage: _fotoUrl,
              ),
              const SizedBox(height: 16),
              propietariosAsync.when(
                loading: () => const CircularProgressIndicator(),
                error: (e, _) => Text(ErrorFormatter.toUserMessage(e)),
                data: (propietarios) => DropdownButtonFormField<Propietario>(
                  initialValue: _propietarioSeleccionado,
                  decoration: const InputDecoration(
                    labelText: 'Cliente *',
                    border: OutlineInputBorder(),
                  ),
                  items: propietarios
                      .map((p) => DropdownMenuItem(
                            value: p,
                            child: Text('${p.nombre} ${p.apellido}'),
                          ))
                      .toList(),
                  onChanged: _isEdit
                      ? null
                      : (v) => setState(() => _propietarioSeleccionado = v),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _guardando ? null : _guardar,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _guardando
                    ? const CircularProgressIndicator()
                    : const Text('Guardar Mascota'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}