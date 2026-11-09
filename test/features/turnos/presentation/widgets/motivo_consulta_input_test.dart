import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/motivo_consulta_input.dart';

Widget _buildInput({
  required TextEditingController controller,
  required GlobalKey<FormState> formKey,
  ValueChanged<String>? onChanged,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Form(
        key: formKey,
        child: MotivoConsultaInput(controller: controller, onChanged: onChanged),
      ),
    ),
  );
}

void main() {
  testWidgets('campo vacío + validate() muestra error', (tester) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidget(_buildInput(controller: controller, formKey: formKey));

    formKey.currentState!.validate();
    await tester.pump();

    expect(find.text('Mínimo 3 caracteres'), findsOneWidget);
  });

  testWidgets('texto de 3+ caracteres no muestra error', (tester) async {
    final controller = TextEditingController(text: 'Control de rutina');
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidget(_buildInput(controller: controller, formKey: formKey));

    formKey.currentState!.validate();
    await tester.pump();

    expect(find.text('Mínimo 3 caracteres'), findsNothing);
  });

  testWidgets('onChanged se invoca al escribir', (tester) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String? changed;
    await tester.pumpWidget(_buildInput(
      controller: controller,
      formKey: formKey,
      onChanged: (v) => changed = v,
    ));

    await tester.enterText(find.byKey(const Key('motivo_consulta_input')), 'Vacuna');

    expect(changed, 'Vacuna');
  });
}
