import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/date_picker_field.dart';

Widget _buildField({
  DateTime? selectedDate,
  required ValueChanged<DateTime> onDateSelected,
}) {
  return MaterialApp(
    home: Scaffold(
      body: DatePickerField(
        selectedDate: selectedDate,
        onDateSelected: onDateSelected,
      ),
    ),
  );
}

void main() {
  testWidgets('muestra placeholder cuando selectedDate es null', (tester) async {
    await tester.pumpWidget(_buildField(onDateSelected: (_) {}));
    expect(find.text('Seleccionar fecha'), findsOneWidget);
  });

  testWidgets('muestra la fecha formateada cuando selectedDate no es null',
      (tester) async {
    await tester.pumpWidget(_buildField(
      selectedDate: DateTime(2026, 8, 15),
      onDateSelected: (_) {},
    ));
    // Fallback dd/MM/yyyy: locale 'es' sin inicializar en entorno de test
    // (mismo comportamiento que consulta_form_page.dart _formatDate).
    expect(find.text('15/08/2026'), findsOneWidget);
  });

  testWidgets('tocar el campo abre el date picker', (tester) async {
    await tester.pumpWidget(_buildField(onDateSelected: (_) {}));
    await tester.tap(find.byKey(const Key('date_picker_field')));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsOneWidget);
  });

  testWidgets('seleccionar una fecha invoca onDateSelected', (tester) async {
    DateTime? picked;
    await tester.pumpWidget(_buildField(
      selectedDate: DateTime(2026, 8, 15),
      onDateSelected: (d) => picked = d,
    ));
    await tester.tap(find.byKey(const Key('date_picker_field')));
    await tester.pumpAndSettle();
    // Confirmar la fecha por default (la inicial) vía el botón OK del diálogo.
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(picked, DateTime(2026, 8, 15));
  });
}
