import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/veterinario_dropdown.dart';

Veterinario _fakeVet(String id, String nombre) => Veterinario(
      id: id,
      nombre: nombre,
      activo: true,
      fechaAlta: DateTime(2026, 1, 1),
    );

Widget _buildDropdown({
  required Future<List<Veterinario>> veterinarios,
  String? value,
  required ValueChanged<String?> onChanged,
}) {
  return ProviderScope(
    overrides: [
      veterinariosActivosDesdeUsuariosProvider.overrideWith(
        (ref) => veterinarios,
      ),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: VeterinarioDropdown(value: value, onChanged: onChanged),
      ),
    ),
  );
}

void main() {
  testWidgets('estado loading muestra indicador', (tester) async {
    await tester.pumpWidget(_buildDropdown(
      veterinarios: Completer<List<Veterinario>>().future,
      onChanged: (_) {},
    ));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('estado data puebla el dropdown con los nombres de veterinarios',
      (tester) async {
    await tester.pumpWidget(_buildDropdown(
      veterinarios: Future.value([
        _fakeVet('vet-1', 'Dra. Ana'),
        _fakeVet('vet-2', 'Dr. Luis'),
      ]),
      onChanged: (_) {},
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('veterinario_dropdown')));
    await tester.pumpAndSettle();
    expect(find.text('Dra. Ana'), findsOneWidget);
    expect(find.text('Dr. Luis'), findsOneWidget);
  });

  testWidgets('seleccionar un item invoca onChanged con el id correcto',
      (tester) async {
    String? selected;
    await tester.pumpWidget(_buildDropdown(
      veterinarios: Future.value([
        _fakeVet('vet-1', 'Dra. Ana'),
        _fakeVet('vet-2', 'Dr. Luis'),
      ]),
      onChanged: (v) => selected = v,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('veterinario_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dr. Luis').last);
    await tester.pumpAndSettle();

    expect(selected, 'vet-2');
  });
}
