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

  testWidgets('tocar el campo de hora inicio abre la grilla de franjas',
      (tester) async {
    await tester.pumpWidget(_buildPicker(
      onHoraInicioChanged: (_) {},
      onHoraFinChanged: (_) {},
    ));
    await tester.tap(find.byKey(const Key('time_slot_picker_inicio')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('time_slot_option_07_00')), findsOneWidget);
  });

  testWidgets('tocar el campo de hora fin abre la grilla de franjas',
      (tester) async {
    await tester.pumpWidget(_buildPicker(
      onHoraInicioChanged: (_) {},
      onHoraFinChanged: (_) {},
    ));
    await tester.tap(find.byKey(const Key('time_slot_picker_fin')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('time_slot_option_07_00')), findsOneWidget);
  });

  testWidgets('la grilla solo ofrece el horario comercial 07:00 a 21:00',
      (tester) async {
    await tester.pumpWidget(_buildPicker(
      onHoraInicioChanged: (_) {},
      onHoraFinChanged: (_) {},
    ));
    await tester.tap(find.byKey(const Key('time_slot_picker_inicio')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('time_slot_option_07_00')), findsOneWidget);
    expect(find.byKey(const Key('time_slot_option_21_00')), findsOneWidget);
    expect(find.byKey(const Key('time_slot_option_06_30')), findsNothing);
    expect(find.byKey(const Key('time_slot_option_21_30')), findsNothing);
    expect(find.byKey(const Key('time_slot_option_00_00')), findsNothing);
    expect(find.byKey(const Key('time_slot_option_23_00')), findsNothing);
  });

  testWidgets('elegir hora inicio llama el callback y sugiere hora fin +30min',
      (tester) async {
    TimeOfDay? inicio;
    TimeOfDay? fin;
    await tester.pumpWidget(_buildPicker(
      onHoraInicioChanged: (h) => inicio = h,
      onHoraFinChanged: (h) => fin = h,
    ));
    await tester.tap(find.byKey(const Key('time_slot_picker_inicio')));
    await tester.pumpAndSettle();

    final opcion = find.byKey(const Key('time_slot_option_10_00'));
    await tester.ensureVisible(opcion);
    await tester.pumpAndSettle();
    await tester.tap(opcion);
    await tester.pumpAndSettle();

    expect(inicio, const TimeOfDay(hour: 10, minute: 0));
    expect(fin, const TimeOfDay(hour: 10, minute: 30));
  });

  testWidgets('elegir hora fin llama el callback con la franja elegida',
      (tester) async {
    TimeOfDay? fin;
    await tester.pumpWidget(_buildPicker(
      onHoraInicioChanged: (_) {},
      onHoraFinChanged: (h) => fin = h,
    ));
    await tester.tap(find.byKey(const Key('time_slot_picker_fin')));
    await tester.pumpAndSettle();

    final opcion = find.byKey(const Key('time_slot_option_11_00'));
    await tester.ensureVisible(opcion);
    await tester.pumpAndSettle();
    await tester.tap(opcion);
    await tester.pumpAndSettle();

    expect(fin, const TimeOfDay(hour: 11, minute: 0));
  });
}
