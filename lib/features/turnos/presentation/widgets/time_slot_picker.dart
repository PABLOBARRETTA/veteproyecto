import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';

/// Hora de apertura del horario de atención comercial.
const TimeOfDay _horaApertura = TimeOfDay(hour: 7, minute: 0);

/// Hora de cierre del horario de atención comercial.
const TimeOfDay _horaCierre = TimeOfDay(hour: 21, minute: 0);

/// Duración de cada franja horaria ofrecida al usuario.
const int _intervaloMinutos = 30;

/// Genera las franjas de atención comercial (07:00 a 21:00 cada 30 minutos).
///
/// Quedan excluidos de la grilla todos los horarios fuera de atención, por lo
/// que el usuario no puede seleccionar turnos de madrugada o noche.
List<TimeOfDay> _franjasAtencion() {
  final franjas = <TimeOfDay>[];
  var minutos = _horaApertura.hour * 60 + _horaApertura.minute;
  final minutoCierre = _horaCierre.hour * 60 + _horaCierre.minute;
  while (minutos <= minutoCierre) {
    franjas.add(TimeOfDay(hour: minutos ~/ 60, minute: minutos % 60));
    minutos += _intervaloMinutos;
  }
  return franjas;
}

String _etiquetaFranja(TimeOfDay hora) =>
    '${hora.hour.toString().padLeft(2, '0')}:'
    '${hora.minute.toString().padLeft(2, '0')}';

Key _claveFranja(TimeOfDay hora) => Key(
      'time_slot_option_${hora.hour.toString().padLeft(2, '0')}_'
      '${hora.minute.toString().padLeft(2, '0')}',
    );

/// Selector presentacional de franja horaria (hora inicio + hora fin).
///
/// Solo permite elegir horarios dentro del horario de atención comercial
/// ([_horaApertura]–[_horaCierre]) en intervalos de [_intervaloMinutos].
class TimeSlotPicker extends StatelessWidget {
  final TimeOfDay? horaInicio;
  final TimeOfDay? horaFin;
  final ValueChanged<TimeOfDay> onHoraInicioChanged;
  final ValueChanged<TimeOfDay> onHoraFinChanged;

  const TimeSlotPicker({
    super.key,
    required this.horaInicio,
    required this.horaFin,
    required this.onHoraInicioChanged,
    required this.onHoraFinChanged,
  });

  Future<TimeOfDay?> _abrirGrilla(
    BuildContext context, {
    required String titulo,
    required TimeOfDay? seleccionActual,
  }) {
    return showModalBottomSheet<TimeOfDay>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _TimeSlotSheet(
        titulo: titulo,
        seleccionActual: seleccionActual,
      ),
    );
  }

  Future<void> _pickInicio(BuildContext context) async {
    final picked = await _abrirGrilla(
      context,
      titulo: 'Hora inicio',
      seleccionActual: horaInicio,
    );
    if (picked == null) return;
    onHoraInicioChanged(picked);

    // Sugiere una hora de fin de 30 minutos, sin salir del horario de atención.
    final finDeseado = picked.hour * 60 + picked.minute + _intervaloMinutos;
    final cierreEnMinutos = _horaCierre.hour * 60 + _horaCierre.minute;
    final finEnMinutos =
        finDeseado > cierreEnMinutos ? cierreEnMinutos : finDeseado;
    onHoraFinChanged(
      TimeOfDay(hour: finEnMinutos ~/ 60, minute: finEnMinutos % 60),
    );
  }

  Future<void> _pickFin(BuildContext context) async {
    final picked = await _abrirGrilla(
      context,
      titulo: 'Hora fin',
      seleccionActual: horaFin,
    );
    if (picked != null) onHoraFinChanged(picked);
  }

  Widget _buildField(
    BuildContext context, {
    required Key key,
    required String label,
    required TimeOfDay? value,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        key: key,
        onTap: onTap,
        child: InputDecorator(
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
          child: Text(value != null ? value.format(context) : '—'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _buildField(
          context,
          key: const Key('time_slot_picker_inicio'),
          label: 'Hora inicio',
          value: horaInicio,
          onTap: () => _pickInicio(context),
        ),
        const SizedBox(width: VeteSpacing.md),
        _buildField(
          context,
          key: const Key('time_slot_picker_fin'),
          label: 'Hora fin',
          value: horaFin,
          onTap: () => _pickFin(context),
        ),
      ],
    );
  }
}

/// Hoja modal con la grilla de franjas de atención comercial.
class _TimeSlotSheet extends StatelessWidget {
  final String titulo;
  final TimeOfDay? seleccionActual;

  const _TimeSlotSheet({required this.titulo, required this.seleccionActual});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(VeteSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: VeteSpacing.md),
            Wrap(
              spacing: VeteSpacing.sm,
              runSpacing: VeteSpacing.sm,
              children: [
                for (final hora in _franjasAtencion())
                  ChoiceChip(
                    key: _claveFranja(hora),
                    label: Text(_etiquetaFranja(hora)),
                    selected: hora == seleccionActual,
                    onSelected: (_) => Navigator.of(context).pop(hora),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
