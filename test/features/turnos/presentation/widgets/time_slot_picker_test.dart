import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/time_slot_picker.dart';

Widget _buildPicker({
  TimeOfDay? horaInicio,
  TimeOfDay? horaFin,
  required ValueChanged<TimeOfDay> onHoraInicioChanged,
  required ValueChanged<TimeOfDay> onHoraFinChanged,
}) {
  return MaterialApp(
    home: Scaffold(
      body: TimeSlotPicker(
        horaInicio: horaInicio,
        horaFin: horaFin,
        onHoraInicioChanged: onHoraInicioChanged,
        onHoraFinChanged: onHoraFinChanged,
      ),
    ),
  );
}

void main() {
  testWidgets('muestra placeholder cuando horaInicio/horaFin son null',
      (tester) async {
    await tester.pumpWidget(_buildPicker(
      onHoraInicioChanged: (_) {},
      onHoraFinChanged: (_) {},
    ));
    expect(find.text('—'), findsNWidgets(2));
  });

  testWidgets('muestra la hora formateada cuando no son null', (tester) async {
    await tester.pumpWidget(_buildPicker(
      horaInicio: const TimeOfDay(hour: 9, minute: 30),
      horaFin: const TimeOfDay(hour: 10, minute: 0),
      onHoraInicioChanged: (_) {},
      onHoraFinChanged: (_) {},
    ));
    expect(find.text('—'), findsNothing);
  });

  testWidgets('tocar el campo de hora inicio abre showTimePicker',
      (tester) async {
    await tester.pumpWidget(_buildPicker(
      onHoraInicioChanged: (_) {},
      onHoraFinChanged: (_) {},
    ));
    await tester.tap(find.byKey(const Key('time_slot_picker_inicio')));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
  });

  testWidgets('tocar el campo de hora fin abre showTimePicker', (tester) async {
    await tester.pumpWidget(_buildPicker(
      onHoraInicioChanged: (_) {},
      onHoraFinChanged: (_) {},
    ));
    await tester.tap(find.byKey(const Key('time_slot_picker_fin')));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
  });
}
