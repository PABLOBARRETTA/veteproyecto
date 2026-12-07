import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/date_picker_field.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/mascota_selector_sheet.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/mascota_selector_tile.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/motivo_consulta_input.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/time_slot_picker.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/veterinario_dropdown.dart';

/// Página de alta/edición de turnos (04-design.md §9, REQ-001/REQ-002).
///
/// En modo edición se permite cambiar fecha/hora junto con mascota,
/// veterinario y motivo; los cambios se persisten vía
/// [RescheduleTurnoUseCase]. Las observaciones quedan en solo lectura.
class TurnoFormPage extends ConsumerStatefulWidget {
  final Turno? existingTurno;

  const TurnoFormPage({super.key, this.existingTurno});

  @override
  ConsumerState<TurnoFormPage> createState() => _TurnoFormPageState();
}

class _TurnoFormPageState extends ConsumerState<TurnoFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _motivoController;
  late final TextEditingController _observacionesController;
  late final bool _isEditMode;

  String? _veterinarioId;
  Mascota? _mascota;
  DateTime? _fecha;
  TimeOfDay? _horaInicio;
  TimeOfDay? _horaFin;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final t = widget.existingTurno;
    _isEditMode = t != null;
    _motivoController = TextEditingController(text: t?.motivo ?? '');
    _observacionesController =
        TextEditingController(text: t?.observaciones ?? '');
    _veterinarioId = t?.veterinarioId;
    _fecha = t?.fechaHoraInicio;
    _horaInicio = t != null ? TimeOfDay.fromDateTime(t.fechaHoraInicio) : null;
    _horaFin = t != null ? TimeOfDay.fromDateTime(t.fechaHoraFin) : null;
  }

  @override
  void dispose() {
    _motivoController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  Future<void> _abrirSelectorMascota() async {
    final mascotas = await ref.read(mascotasListProvider.future);
    if (!mounted) return;
    final seleccionada = await showModalBottomSheet<Mascota>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => MascotaSelectorSheet(mascotas: mascotas),
    );
    if (seleccionada != null) setState(() => _mascota = seleccionada);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_veterinarioId == null ||
        (!_isEditMode && _mascota == null) ||
        _fecha == null ||
        _horaInicio == null ||
        _horaFin == null) {
      setState(() => _errorMessage =
          'Completá todos los campos requeridos antes de guardar');
      return;
    }

    final fecha = _fecha!;
    final inicio = DateTime(fecha.year, fecha.month, fecha.day,
        _horaInicio!.hour, _horaInicio!.minute);
    final fin = DateTime(
        fecha.year, fecha.month, fecha.day, _horaFin!.hour, _horaFin!.minute);

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final observaciones = _observacionesController.text.trim();

    try {
      final Turno resultado;
      if (_isEditMode) {
        resultado = await ref.read(rescheduleTurnoUseCaseProvider).call(
              turnoId: widget.existingTurno!.id,
              nuevaFechaHoraInicio: inicio,
              nuevaFechaHoraFin: fin,
              mascotaId: _mascota?.id,
              veterinarioId: _veterinarioId,
              motivo: _motivoController.text.trim(),
            );
      } else {
        resultado = await ref.read(createTurnoUseCaseProvider).call(
              veterinarioId: _veterinarioId!,
              mascotaId: _mascota!.id,
              fechaHoraInicio: inicio,
              fechaHoraFin: fin,
              motivo: _motivoController.text.trim(),
              observaciones: observaciones.isEmpty ? null : observaciones,
            );
      }
      invalidateRecordatorios(ref.invalidate);
      if (mounted) Navigator.of(context).pop(resultado);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = ErrorFormatter.toUserMessage(e);
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // En modo edición la mascota se resuelve async si todavía no se eligió
    // una nueva; en modo creación es el estado local seleccionado en el modal.
    final mascotaMostrada = _mascota ??
        (_isEditMode
            ? ref.watch(mascotaByIdProvider(widget.existingTurno!.mascotaId)).value
            : null);

    return Scaffold(
      appBar: VeteAppBar(title: _isEditMode ? 'Editar Turno' : 'Nuevo Turno'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(VeteSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DatePickerField(
                selectedDate: _fecha,
                onDateSelected: (d) => setState(() => _fecha = d),
              ),
              const SizedBox(height: VeteSpacing.lg),
              TimeSlotPicker(
                horaInicio: _horaInicio,
                horaFin: _horaFin,
                onHoraInicioChanged: (h) => setState(() => _horaInicio = h),
                onHoraFinChanged: (h) => setState(() => _horaFin = h),
              ),
              const SizedBox(height: VeteSpacing.lg),
              VeterinarioDropdown(
                value: _veterinarioId,
                onChanged: (v) => setState(() => _veterinarioId = v),
              ),
              const SizedBox(height: VeteSpacing.lg),
              MascotaSelectorTile(
                mascota: mascotaMostrada,
                onTap: _abrirSelectorMascota,
              ),
              const SizedBox(height: VeteSpacing.lg),
              MotivoConsultaInput(controller: _motivoController),
              const SizedBox(height: VeteSpacing.lg),
              IgnorePointer(
                ignoring: _isEditMode,
                child: TextFormField(
                  key: const Key('observaciones_input'),
                  controller: _observacionesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Observaciones',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: VeteSpacing.lg),
                Text(
                  _errorMessage!,
                  key: const Key('turno_form_error'),
                  style: const TextStyle(color: Colors.red),
                ),
              ],
              const SizedBox(height: VeteSpacing.lg),
              ElevatedButton(
                key: const Key('btn_guardar_turno'),
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isEditMode ? 'Guardar cambios' : 'Crear turno'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
