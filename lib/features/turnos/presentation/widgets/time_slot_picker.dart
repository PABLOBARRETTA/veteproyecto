import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';

/// Selector presentacional de franja horaria (hora inicio + hora fin).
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

  Future<void> _pick(
    BuildContext context,
    TimeOfDay? initial,
    ValueChanged<TimeOfDay> onChanged,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initial ?? TimeOfDay.now(),
    );
    if (picked != null) onChanged(picked);
  }

  Widget _buildField(
    BuildContext context, {
    required Key key,
    required String label,
    required TimeOfDay? value,
    required ValueChanged<TimeOfDay> onChanged,
  }) {
    return Expanded(
      child: InkWell(
        key: key,
        onTap: () => _pick(context, value, onChanged),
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
          onChanged: onHoraInicioChanged,
        ),
        const SizedBox(width: VeteSpacing.md),
        _buildField(
          context,
          key: const Key('time_slot_picker_fin'),
          label: 'Hora fin',
          value: horaFin,
          onChanged: onHoraFinChanged,
        ),
      ],
    );
  }
}
